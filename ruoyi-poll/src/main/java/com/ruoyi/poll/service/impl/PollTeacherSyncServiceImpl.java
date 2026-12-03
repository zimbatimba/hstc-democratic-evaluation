package com.ruoyi.poll.service.impl;

import java.util.ArrayList;
import java.util.Collections;
import java.util.Date;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;

import com.ruoyi.common.exception.ServiceException;
import com.ruoyi.common.utils.DateUtils;
import com.ruoyi.common.utils.StringUtils;
import com.ruoyi.poll.config.PollDataCenterProperties;
import com.ruoyi.poll.domain.PollTeacherInfo;
import com.ruoyi.poll.mapper.PollTeacherMapper;
import com.ruoyi.poll.service.IPollDataCenterClient;
import com.ruoyi.poll.service.IPollTeacherSyncService;

/**
 * 教师信息同步（数据中心 api 按需同步）。
 * <p>
 * 开关关闭时直接拒绝，不发外部请求；拉取后清洗（工号/姓名必填、按工号去重）再用
 * 单条批量 upsert 落库——一条 SQL 即原子，避免把外部 HTTP 调用包进数据库事务。
 */
@Service
public class PollTeacherSyncServiceImpl implements IPollTeacherSyncService
{
    private static final Logger log = LoggerFactory.getLogger(PollTeacherSyncServiceImpl.class);

    /** 在职 */
    private static final String STATUS_ON_JOB = "0";

    @Autowired
    private PollDataCenterProperties properties;

    @Autowired
    private IPollDataCenterClient dataCenterClient;

    @Autowired
    private PollTeacherMapper pollTeacherMapper;

    @Override
    public boolean isEnabled()
    {
        return properties.isEnabled();
    }

    @Override
    public int syncTeachers()
    {
        if (!properties.isEnabled())
        {
            throw new ServiceException("教师信息同步未启用：请先配置 poll.datacenter.enabled=true");
        }

        List<PollTeacherInfo> rows = dataCenterClient.fetchTeachers();
        List<PollTeacherInfo> cleaned = clean(rows);
        if (cleaned.isEmpty())
        {
            log.warn("数据中心未返回有效教师信息（原始 {} 条），本次不写库", sizeOf(rows));
            return 0;
        }

        int count = pollTeacherMapper.upsertBatch(cleaned);
        log.info("教师信息同步完成：数据中心返回 {} 条，有效 {} 条，写入 {} 行", sizeOf(rows), cleaned.size(), count);
        return cleaned.size();
    }

    @Override
    public List<PollTeacherInfo> selectTeacherList(PollTeacherInfo query)
    {
        return pollTeacherMapper.selectTeacherList(query);
    }

    /**
     * 清洗：工号、姓名必填（缺一即跳过）；同工号以最后一条为准；补齐状态与同步时间。
     */
    private List<PollTeacherInfo> clean(List<PollTeacherInfo> rows)
    {
        if (rows == null || rows.isEmpty())
        {
            return Collections.emptyList();
        }

        Map<String, PollTeacherInfo> deduped = new LinkedHashMap<>();
        Date now = DateUtils.getNowDate();
        int skipped = 0;
        for (PollTeacherInfo row : rows)
        {
            if (row == null)
            {
                continue;
            }
            String gh = StringUtils.trim(row.getGh());
            String xm = StringUtils.trim(row.getXm());
            if (StringUtils.isBlank(gh) || StringUtils.isBlank(xm))
            {
                skipped++;
                continue;
            }
            row.setGh(gh);
            row.setXm(xm);
            row.setSzdw(StringUtils.trim(row.getSzdw()));
            row.setStatus(StringUtils.isBlank(row.getStatus()) ? STATUS_ON_JOB : row.getStatus());
            row.setLastSyncTime(now);
            deduped.put(gh, row);
        }
        if (skipped > 0)
        {
            log.warn("教师信息同步跳过 {} 条无效数据（工号或姓名为空）", skipped);
        }
        return new ArrayList<>(deduped.values());
    }

    private int sizeOf(List<PollTeacherInfo> rows)
    {
        return rows == null ? 0 : rows.size();
    }
}
