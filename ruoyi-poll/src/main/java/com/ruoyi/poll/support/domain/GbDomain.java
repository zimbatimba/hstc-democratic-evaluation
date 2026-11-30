package com.ruoyi.poll.support.domain;

import java.util.ArrayList;
import java.util.Date;
import java.util.List;

import jakarta.servlet.http.HttpServletResponse;

import org.springframework.beans.BeanUtils;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Component;
import org.springframework.web.multipart.MultipartFile;

import com.ruoyi.common.exception.ServiceException;
import com.ruoyi.common.utils.StringUtils;
import com.ruoyi.common.utils.poi.ExcelUtil;
import com.ruoyi.poll.constant.PollEnums.TargetType;
import com.ruoyi.poll.domain.PollGbDetail;
import com.ruoyi.poll.domain.PollGbItemSnapshot;
import com.ruoyi.poll.domain.PollGbResult;
import com.ruoyi.poll.domain.PollGbScoreSnapshot;
import com.ruoyi.poll.domain.PollGbTarget;
import com.ruoyi.poll.domain.vo.PollEvalItem;
import com.ruoyi.poll.domain.vo.PollItemAgg;
import com.ruoyi.poll.domain.vo.PollParticipationVo;
import com.ruoyi.poll.domain.vo.PollResultInsertBo;
import com.ruoyi.poll.domain.vo.PollResultItemRow;
import com.ruoyi.poll.domain.vo.PollTargetRow;
import com.ruoyi.poll.domain.vo.PollTargetVo;
import com.ruoyi.poll.domain.vo.PollUnmatchedUserVo;
import com.ruoyi.poll.domain.vo.PollUnsentItem;
import com.ruoyi.poll.domain.vo.ScoreRowVo;
import com.ruoyi.poll.mapper.PollGbMapper;
import com.ruoyi.poll.mapper.PollGbTargetMapper;

/**
 * 干部域（poll_gb_*）
 * <p>
 * 只保留干部特有的部分：实体转换、唯一键 (batch_id, gh)、Excel 列结构、必填字段；
 * 批量写入/导入循环/比率等通用逻辑在 {@link PollDomainSupport}/{@link TargetImporter}。
 */
@Component
public class GbDomain implements PollDomain
{
    @Autowired
    private PollGbTargetMapper targetMapper;

    @Autowired
    private PollGbMapper mapper;

    @Override
    public TargetType type()
    {
        return TargetType.GB;
    }

    @Override
    public String label()
    {
        return TargetType.GB.getLabel();
    }

    // ------------------------------------------------------------------ 对象

    @Override
    public List<PollTargetRow> selectTargetList(PollTargetVo query)
    {
        requireBatch(query);
        List<PollGbTarget> list = targetMapper.selectGbTargetList(toQuery(query));
        List<PollTargetRow> rows = new ArrayList<>(list.size());
        for (PollGbTarget t : list)
        {
            rows.add(toRow(t));
        }
        return rows;
    }

    @Override
    public PollTargetRow selectTargetById(Long batchId, Long id)
    {
        PollGbTarget t = targetMapper.selectGbTargetById(batchId, id);
        if (t == null)
        {
            throw new ServiceException("干部对象不存在");
        }
        return toRow(t);
    }

    @Override
    public int insertTarget(PollTargetVo vo)
    {
        PollGbTarget t = toEntity(vo);
        normalize(t);
        if (targetMapper.countByGh(vo.getBatchId(), t.getGh(), null) > 0)
        {
            throw new ServiceException("同届工号已存在：" + t.getGh());
        }
        return targetMapper.insertGbTarget(t);
    }

    @Override
    public int updateTarget(PollTargetVo vo)
    {
        if (vo.getId() == null)
        {
            throw new ServiceException("缺少对象 id");
        }
        PollGbTarget t = toEntity(vo);
        normalize(t);
        if (targetMapper.countByGh(vo.getBatchId(), t.getGh(), t.getId()) > 0)
        {
            throw new ServiceException("同届工号已存在：" + t.getGh());
        }
        return targetMapper.updateGbTarget(t);
    }

    @Override
    public int updateTargetStatus(Long batchId, Long id, String status)
    {
        return targetMapper.updateStatus(batchId, id, status);
    }

    @Override
    public int deleteTargets(Long batchId, Long[] ids)
    {
        int votes = targetMapper.countResultsByTargets(batchId, ids);
        if (votes > 0)
        {
            throw new ServiceException("选中的干部已有 " + votes + " 张票，不能删除；如不再测评请停用");
        }
        return targetMapper.deleteGbTargetsByIds(batchId, ids);
    }

    @Override
    public String importTargets(Long batchId, MultipartFile file) throws Exception
    {
        List<PollGbTarget> list = new ExcelUtil<>(PollGbTarget.class).importExcel(file.getInputStream());
        return TargetImporter.run(batchId, list, new TargetImporter.Hooks<PollGbTarget>()
        {
            @Override
            public String validate(PollGbTarget t)
            {
                return validateRow(t);
            }

            @Override
            public void normalize(PollGbTarget t)
            {
                GbDomain.this.normalize(t);
            }

            @Override
            public void setBatchId(PollGbTarget t, Long id)
            {
                t.setBatchId(id);
            }

            @Override
            public String bizKey(PollGbTarget t)
            {
                return t.getGh();
            }

            @Override
            public PollGbTarget findByBizKey(Long id, String key)
            {
                return targetMapper.selectGbTargetByGh(id, key);
            }

            @Override
            public Long idOf(PollGbTarget t)
            {
                return t.getId();
            }

            @Override
            public void setId(PollGbTarget t, Long id)
            {
                t.setId(id);
            }

            @Override
            public int insert(PollGbTarget t)
            {
                return targetMapper.insertGbTarget(t);
            }

            @Override
            public int update(PollGbTarget t)
            {
                return targetMapper.updateGbTarget(t);
            }
        });
    }

    @Override
    public void importTemplate(HttpServletResponse response)
    {
        new ExcelUtil<>(PollGbTarget.class).importTemplateExcel(response, "干部对象");
    }

    @Override
    public void exportTargets(HttpServletResponse response, PollTargetVo query)
    {
        List<PollGbTarget> list = targetMapper.selectGbTargetList(toQuery(query));
        for (PollGbTarget t : list)
        {
            t.setTargetType(TargetType.GB.getCode());
        }
        new ExcelUtil<>(PollGbTarget.class).exportExcel(response, list, "干部对象");
    }

    // ------------------------------------------------------------------ 明细 / 待办

    @Override
    public int countDetails(Long taskId)
    {
        return mapper.countDetails(taskId);
    }

    @Override
    public int countSubmitted(Long taskId)
    {
        return mapper.countSubmitted(taskId);
    }

    @Override
    public int countResults(Long taskId)
    {
        return mapper.countResults(taskId);
    }

    @Override
    public List<PollUnmatchedUserVo> selectUnmatchedBenUsers(Long batchId)
    {
        return mapper.selectUnmatchedBenUsers(batchId);
    }

    @Override
    public int deleteDetails(Long taskId)
    {
        return mapper.deleteDetails(taskId);
    }

    @Override
    public int dispatch(Long taskId)
    {
        List<PollGbDetail> matrix = mapper.selectMatrix(taskId);
        if (matrix.isEmpty())
        {
            throw new ServiceException("没有匹配到任何干部对象，请检查名册单位与对象单位是否一致");
        }
        mapper.deleteDetails(taskId);
        PollDomainSupport.insertInBatches(matrix, PollDomainSupport.BATCH_SIZE, mapper::insertDetails);
        return matrix.size();
    }

    @Override
    public List<PollEvalItem> selectPending(Long userId)
    {
        return mapper.selectPending(userId);
    }

    @Override
    public PollEvalItem selectForm(Long detailId, Long userId)
    {
        return mapper.selectForm(detailId, userId);
    }

    @Override
    public int markSubmitted(Long detailId, Long userId, Date submitTime)
    {
        return mapper.markSubmitted(detailId, userId, submitTime);
    }

    @Override
    public int insertResult(PollResultInsertBo bo)
    {
        PollGbResult r = new PollGbResult();
        BeanUtils.copyProperties(bo, r);
        return mapper.insertResult(r);
    }

    @Override
    public int countMyDetails(Long userId)
    {
        return mapper.countMyDetails(userId);
    }

    @Override
    public int countMySubmitted(Long userId)
    {
        return mapper.countMySubmitted(userId);
    }

    @Override
    public List<PollUnsentItem> selectUnsubmitted(Long taskId)
    {
        return mapper.selectUnsubmitted(taskId);
    }

    // ------------------------------------------------------------------ 结果

    @Override
    public List<ScoreRowVo> selectScoreRows(Long taskId)
    {
        return mapper.selectScoreRows(taskId);
    }

    @Override
    public List<ScoreRowVo> selectScoreSnapshots(Long taskId)
    {
        return mapper.selectScoreSnapshots(taskId);
    }

    @Override
    public List<ScoreRowVo> selectScoreAgg(Long taskId)
    {
        return mapper.selectScoreAgg(taskId);
    }

    @Override
    public List<PollResultItemRow> selectItemRows(Long taskId)
    {
        return mapper.selectItemRows(taskId);
    }

    @Override
    public List<PollResultItemRow> selectItemRowsByTarget(Long taskId, Long targetId)
    {
        return mapper.selectItemRowsByTarget(taskId, targetId);
    }

    @Override
    public List<PollItemAgg> selectItemSnapshots(Long taskId)
    {
        List<PollGbItemSnapshot> list = mapper.selectAllItemSnapshots(taskId);
        List<PollItemAgg> items = new ArrayList<>(list.size());
        for (PollGbItemSnapshot s : list)
        {
            PollItemAgg agg = new PollItemAgg();
            BeanUtils.copyProperties(s, agg);
            items.add(agg);
        }
        return items;
    }

    @Override
    public List<PollParticipationVo> selectParticipation(Long taskId)
    {
        return mapper.selectParticipation(taskId);
    }

    // ------------------------------------------------------------------ 快照写入

    @Override
    public int deleteSnapshots(Long taskId)
    {
        mapper.deleteScoreSnapshots(taskId);
        mapper.deleteItemSnapshots(taskId);
        return 1;
    }

    @Override
    public int insertScoreSnapshots(Long taskId, List<ScoreRowVo> rows)
    {
        List<PollGbScoreSnapshot> list = new ArrayList<>(rows.size());
        for (ScoreRowVo row : rows)
        {
            PollGbScoreSnapshot s = new PollGbScoreSnapshot();
            s.setTaskId(taskId);
            BeanUtils.copyProperties(row, s);
            list.add(s);
        }
        PollDomainSupport.insertInBatches(list, PollDomainSupport.BATCH_SIZE, mapper::insertScoreSnapshots);
        return list.size();
    }

    @Override
    public int insertItemSnapshots(Long taskId, List<PollItemAgg> items)
    {
        List<PollGbItemSnapshot> list = new ArrayList<>(items.size());
        for (PollItemAgg agg : items)
        {
            PollGbItemSnapshot s = new PollGbItemSnapshot();
            s.setTaskId(taskId);
            BeanUtils.copyProperties(agg, s);
            list.add(s);
        }
        PollDomainSupport.insertInBatches(list, PollDomainSupport.BATCH_SIZE, mapper::insertItemSnapshots);
        return list.size();
    }

    // ------------------------------------------------------------------ 干部特有：转换与字段规则

    private void requireBatch(PollTargetVo query)
    {
        if (query == null || query.getBatchId() == null)
        {
            throw new ServiceException("请先选择届");
        }
    }

    private PollTargetRow toRow(PollGbTarget t)
    {
        PollTargetRow row = new PollTargetRow();
        row.setId(t.getId());
        row.setBatchId(t.getBatchId());
        row.setTargetType(TargetType.GB.getCode());
        row.setDeptType(t.getDeptType());
        row.setMc(t.getMc());
        row.setSzdw(t.getSzdw());
        row.setZw(t.getZw());
        row.setGh(t.getGh());
        row.setSort(t.getSort());
        row.setStatus(t.getStatus());
        row.setCreateTime(t.getCreateTime());
        return row;
    }

    private PollGbTarget toQuery(PollTargetVo q)
    {
        PollGbTarget t = new PollGbTarget();
        t.setBatchId(q.getBatchId());
        t.setGh(q.getGh());
        t.setMc(q.getMc());
        t.setSzdw(q.getSzdw());
        t.setDeptType(q.getDeptType());
        t.setStatus(q.getStatus());
        return t;
    }

    private PollGbTarget toEntity(PollTargetVo v)
    {
        PollGbTarget t = new PollGbTarget();
        t.setId(v.getId());
        t.setBatchId(v.getBatchId());
        t.setGh(v.getGh());
        t.setDeptType(v.getDeptType());
        t.setMc(v.getMc());
        t.setSzdw(v.getSzdw());
        t.setZw(v.getZw());
        t.setSort(v.getSort());
        t.setStatus(v.getStatus());
        return t;
    }

    /** 干部：必填 工号/姓名/所在单位，有 zw */
    private void normalize(PollGbTarget t)
    {
        if (StringUtils.isEmpty(t.getGh()))
        {
            throw new ServiceException("工号不能为空");
        }
        if (StringUtils.isEmpty(t.getMc()))
        {
            throw new ServiceException("姓名不能为空");
        }
        if (StringUtils.isEmpty(t.getSzdw()))
        {
            throw new ServiceException("所在单位不能为空");
        }
        t.setGh(t.getGh().trim());
        t.setMc(t.getMc().trim());
        t.setSzdw(t.getSzdw().trim());
        if (!PollDomainSupport.isValidDeptType(t.getDeptType()))
        {
            throw new ServiceException("单位类型只能是 1（教学科研）或 2（党政教辅）");
        }
        if (!PollDomainSupport.isValidStatus(t.getStatus()))
        {
            throw new ServiceException("状态只能是 0（启用）或 1（停用）");
        }
        if (StringUtils.isEmpty(t.getDeptType()))
        {
            t.setDeptType("1");
        }
        if (StringUtils.isEmpty(t.getStatus()))
        {
            t.setStatus("0");
        }
        if (t.getSort() == null)
        {
            t.setSort(0);
        }
    }

    private String validateRow(PollGbTarget t)
    {
        if (StringUtils.isEmpty(t.getGh()))
        {
            return "工号不能为空";
        }
        if (StringUtils.isEmpty(t.getMc()))
        {
            return "姓名不能为空";
        }
        if (StringUtils.isEmpty(t.getSzdw()))
        {
            return "所在单位不能为空";
        }
        String error = PollDomainSupport.validateDeptType(t.getDeptType());
        return error != null ? error : PollDomainSupport.validateStatus(t.getStatus());
    }
}