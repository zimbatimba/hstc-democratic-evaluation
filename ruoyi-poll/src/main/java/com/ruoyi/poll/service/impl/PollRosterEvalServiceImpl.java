package com.ruoyi.poll.service.impl;

import java.math.BigDecimal;
import java.util.Collections;
import java.util.Date;
import java.util.HashMap;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.UUID;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import com.github.pagehelper.PageHelper;
import com.ruoyi.common.exception.ServiceException;
import com.ruoyi.common.utils.SecurityUtils;
import com.ruoyi.common.utils.StringUtils;
import com.ruoyi.poll.constant.PollConstants;
import com.ruoyi.poll.constant.PollEnums.TargetType;
import com.ruoyi.poll.domain.PollTask;
import com.ruoyi.poll.domain.PollUser;
import com.ruoyi.poll.domain.vo.PollEvalItem;
import com.ruoyi.poll.domain.vo.PollFormVo;
import com.ruoyi.poll.domain.vo.PollItem;
import com.ruoyi.poll.domain.vo.PollMyProgressVo;
import com.ruoyi.poll.domain.vo.PollResultInsertBo;
import com.ruoyi.poll.domain.vo.PollSubmitBo;
import com.ruoyi.poll.mapper.PollTaskMapper;
import com.ruoyi.poll.mapper.PollUserMapper;
import com.ruoyi.poll.service.IPollRosterEvalService;
import com.ruoyi.poll.support.domain.DetailStore;
import com.ruoyi.poll.support.domain.PollDomainRouter;
import com.ruoyi.poll.support.domain.PollDomainSupport;

/**
 * 在线测评（M6，v3.1）
 * <p>
 * 身份解析：登录账号 = 工号 → 当前任务所属届的 poll_user.id。
 * 提交只认自己的、未交的、任务进行中的明细；条件更新 status=0 抢票。
 * 双域差异由 {@link PollDomain} 承担，本类不再按类型分支。
 */
@Service
public class PollRosterEvalServiceImpl implements IPollRosterEvalService
{
    @Autowired
    private PollTaskMapper pollTaskMapper;

    @Autowired
    private PollUserMapper pollUserMapper;

    @Autowired
    private PollDomainRouter domainRouter;

    @Override
    public List<PollEvalItem> selectPending(TargetType type)
    {
        PollUser roster = currentRoster(type);
        if (roster == null)
        {
            return Collections.emptyList();
        }
        return details(type).selectPending(roster.getId());
    }

    @Override
    public List<PollEvalItem> selectPending(TargetType type, int pageNum, int pageSize)
    {
        PollUser roster = currentRoster(type);
        if (roster == null)
        {
            return Collections.emptyList();
        }
        // PageHelper 必须在目标查询前开启：前面已经查过任务/名册，不能放到 Controller
        PageHelper.startPage(pageNum, pageSize);
        return details(type).selectPending(roster.getId());
    }

    @Override
    public PollFormVo selectForm(TargetType type, Long detailId)
    {
        PollUser roster = currentRoster(type);
        if (roster == null)
        {
            throw new ServiceException("您不在本届名册中");
        }
        PollEvalItem item = details(type).selectForm(detailId, roster.getId());
        if (item == null)
        {
            throw new ServiceException("该测评已提交或无权查看");
        }

        PollFormVo vo = new PollFormVo();
        vo.setDetailId(item.getDetailId());
        vo.setTaskId(item.getTaskId());
        vo.setTargetId(item.getTargetId());
        vo.setTargetType(item.getTargetType());
        vo.setIdentityType(item.getIdentityType());
        vo.setMc(item.getMc());
        vo.setSzdw(item.getSzdw());
        vo.setZw(item.getZw());
        vo.setSort(item.getSort());
        vo.setItems(PollConstants.itemsOf(item.getTargetType()));
        return vo;
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public void submit(PollSubmitBo bo)
    {
        TargetType type = TargetType.fromPath(bo.getType());
        if (type == null)
        {
            throw new ServiceException("测评类型只能是 bz 或 gb");
        }
        if (bo.getDetailId() == null)
        {
            throw new ServiceException("缺少明细 id");
        }

        PollUser roster = currentRoster(type);
        if (roster == null)
        {
            throw new ServiceException("您不在本届名册中");
        }
        DetailStore details = details(type);
        PollEvalItem item = details.selectForm(bo.getDetailId(), roster.getId());
        if (item == null)
        {
            throw new ServiceException("该测评已提交或无权提交");
        }

        // 1. 总体评价必选
        String overall = bo.getOverall();
        if (StringUtils.isEmpty(overall) || !PollConstants.scoreMap().containsKey(overall))
        {
            throw new ServiceException("请选择“总体评价”");
        }

        // 2. 分项可空，填了必须合法
        Map<String, String> subItems = bo.getSubItems() == null ? new HashMap<>() : bo.getSubItems();
        Set<String> validCodes = new HashSet<>();
        for (PollItem it : PollConstants.itemsOf(type.getCode()))
        {
            validCodes.add(it.getCode());
        }
        for (Map.Entry<String, String> e : subItems.entrySet())
        {
            if (!validCodes.contains(e.getKey()))
            {
                throw new ServiceException("非法的评价项：" + e.getKey());
            }
            if (StringUtils.isNotEmpty(e.getValue()) && !PollConstants.scoreMap().containsKey(e.getValue()))
            {
                throw new ServiceException("非法的评价等次：" + e.getValue());
            }
        }

        // 3. 抢状态：0 -> 1，影响 0 行说明重复提交
        int rows = details.markSubmitted(bo.getDetailId(), roster.getId(), new Date());
        if (rows == 0)
        {
            throw new ServiceException("提交失败：该测评已被提交");
        }

        // 4. 落匿名结果：只写身份，不写工号；票根随机
        PollResultInsertBo result = new PollResultInsertBo();
        result.setTaskId(item.getTaskId());
        result.setTargetId(item.getTargetId());
        result.setIdentityType(item.getIdentityType());
        result.setTicketCode(UUID.randomUUID().toString().replace("-", ""));
        result.setOverallScore(PollConstants.scoreOf(overall));
        result.setSubItemsJson(buildJson(overall, subItems));
        details.insertResult(result);
    }

    @Override
    public PollMyProgressVo progress()
    {
        PollMyProgressVo vo = new PollMyProgressVo();
        vo.setBz(progressOf(TargetType.BZ));
        vo.setGb(progressOf(TargetType.GB));
        return vo;
    }

    // ------------------------------------------------------------------ 内部

    private DetailStore details(TargetType type)
    {
        return domainRouter.details(type);
    }

    private PollMyProgressVo.TaskProgress progressOf(TargetType type)
    {
        PollMyProgressVo.TaskProgress progress = new PollMyProgressVo.TaskProgress();
        PollUser roster = currentRoster(type);
        if (roster == null)
        {
            progress.setTotal(0);
            progress.setSubmitted(0);
            progress.setRate(BigDecimal.ZERO.setScale(2));
            return progress;
        }
        DetailStore details = details(type);
        int total = details.countMyDetails(roster.getId());
        int submitted = details.countMySubmitted(roster.getId());
        PollTask task = pollTaskMapper.selectCurrentTask((long) type.getCode());
        progress.setTaskId(task == null ? null : task.getId());
        progress.setTotal(total);
        progress.setSubmitted(submitted);
        progress.setRate(PollDomainSupport.rate(submitted, total));
        return progress;
    }

    /** 当前届名册行：登录名 = 工号 */
    private PollUser currentRoster(TargetType type)
    {
        PollTask task = pollTaskMapper.selectCurrentTask((long) type.getCode());
        if (task == null)
        {
            return null;
        }
        String gh = SecurityUtils.getUsername();
        if (StringUtils.isEmpty(gh))
        {
            return null;
        }
        return pollUserMapper.selectPollUserByGh(task.getBatchId(), gh);
    }

    private String buildJson(String overall, Map<String, String> subItems)
    {
        StringBuilder sb = new StringBuilder("{");
        sb.append("\"ztpj\":\"").append(overall).append("\"");
        for (Map.Entry<String, String> e : subItems.entrySet())
        {
            if (StringUtils.isEmpty(e.getValue()))
            {
                continue;
            }
            sb.append(",\"").append(e.getKey()).append("\":\"").append(e.getValue()).append("\"");
        }
        return sb.append("}").toString();
    }
}