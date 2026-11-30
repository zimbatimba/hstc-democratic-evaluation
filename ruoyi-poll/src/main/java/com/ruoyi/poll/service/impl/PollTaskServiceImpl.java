package com.ruoyi.poll.service.impl;

import java.math.BigDecimal;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import com.alibaba.fastjson2.JSON;
import com.alibaba.fastjson2.JSONArray;
import com.alibaba.fastjson2.JSONObject;
import com.ruoyi.common.exception.ServiceException;
import com.ruoyi.common.utils.SecurityUtils;
import com.ruoyi.common.utils.StringUtils;
import com.ruoyi.poll.constant.PollConstants;
import com.ruoyi.poll.constant.PollEnums.TargetType;
import com.ruoyi.poll.domain.PollBatch;
import com.ruoyi.poll.domain.PollTask;
import com.ruoyi.poll.domain.PollWeightRule;
import com.ruoyi.poll.domain.vo.PollItemAgg;
import com.ruoyi.poll.domain.vo.PollResultItemRow;
import com.ruoyi.poll.domain.vo.PollTaskProgressVo;
import com.ruoyi.poll.domain.vo.PollUnmatchedUserVo;
import com.ruoyi.poll.domain.vo.PollUnsentItem;
import com.ruoyi.poll.domain.vo.ScoreRowVo;
import com.ruoyi.poll.mapper.PollBatchMapper;
import com.ruoyi.poll.mapper.PollTaskMapper;
import com.ruoyi.poll.mapper.PollWeightRuleMapper;
import com.ruoyi.poll.service.IPollTaskService;
import com.ruoyi.poll.support.PollGuard;
import com.ruoyi.poll.support.ScoreCalculator;
import com.ruoyi.poll.support.domain.DetailStore;
import com.ruoyi.poll.support.domain.PollDomainRouter;
import com.ruoyi.poll.support.domain.PollDomainSupport;
import com.ruoyi.poll.support.domain.ResultStore;

/**
 * 任务与下发（M5，v3.1）
 * <p>
 * 生命周期：准备期（无 detail）→ 下发（写 detail、冻结权重）→ 开放期 → 结束（对账 + 快照 + archive_time）。
 * 双域差异已下沉到 {@link PollDomain}，本类不再出现 isBz() 分支。
 */
@Service
public class PollTaskServiceImpl implements IPollTaskService
{
    @Autowired
    private PollTaskMapper pollTaskMapper;

    @Autowired
    private PollBatchMapper pollBatchMapper;

    @Autowired
    private PollWeightRuleMapper pollWeightRuleMapper;

    @Autowired
    private PollGuard pollGuard;

    @Autowired
    private PollDomainRouter domainRouter;

    @Override
    public List<PollTask> selectPollTaskList(PollTask pollTask)
    {
        return pollTaskMapper.selectPollTaskList(pollTask);
    }

    @Override
    public PollTask selectPollTaskById(Long id)
    {
        return pollTaskMapper.selectPollTaskById(id);
    }

    @Override
    public PollTask selectCurrentTask(Long targetType)
    {
        return pollTaskMapper.selectCurrentTask(targetType);
    }

    @Override
    public int insertPollTask(PollTask pollTask)
    {
        if (pollTask.getBatchId() == null)
        {
            throw new ServiceException("请先选择届");
        }
        if (pollTask.getTargetType() == null
                || TargetType.fromCode(pollTask.getTargetType().intValue()) == null)
        {
            throw new ServiceException("任务类型只能是 1（班子）或 2（干部）");
        }
        PollBatch batch = pollBatchMapper.selectPollBatchById(pollTask.getBatchId());
        if (batch == null)
        {
            throw new ServiceException("届不存在");
        }
        if (batch.getStatus() != null && batch.getStatus() == PollConstants.BATCH_FINISHED)
        {
            throw new ServiceException("届次已结束，不能再创建任务");
        }
        PollTask exists = pollTaskMapper.selectByBatchAndType(pollTask.getBatchId(), pollTask.getTargetType());
        if (exists != null)
        {
            throw new ServiceException("该届已有" + typeName(pollTask.getTargetType()) + "任务，不能重复创建");
        }
        PollTask running = pollTaskMapper.selectCurrentTask(pollTask.getTargetType());
        if (running != null && !running.getBatchId().equals(pollTask.getBatchId()))
        {
            throw new ServiceException("已有进行中的" + typeName(pollTask.getTargetType())
                    + "任务（" + running.getTaskName() + "），请先结束它");
        }
        pollTask.setStatus(PollConstants.TASK_RUNNING);
        return pollTaskMapper.insertPollTask(pollTask);
    }

    @Override
    public int updatePollTask(PollTask pollTask)
    {
        // 任务没有可编辑字段：状态流转必须走 下发/撤回/结束
        throw new ServiceException("任务不支持直接修改，请使用下发、撤回或结束操作");
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int deletePollTaskByIds(Long[] ids)
    {
        if (ids == null || ids.length == 0)
        {
            return 0;
        }
        for (Long id : ids)
        {
            PollTask task = pollTaskMapper.selectPollTaskById(id);
            if (task == null)
            {
                continue;
            }
            if (task.getArchiveTime() != null)
            {
                throw new ServiceException("「" + task.getTaskName() + "」已归档，不能删除");
            }
            pollGuard.assertNoVotes(id);
            domainRouter.details(task.getTargetType()).deleteDetails(id);
        }
        return pollTaskMapper.deletePollTaskByIds(ids);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int dispatch(Long taskId)
    {
        PollTask task = requireTask(taskId);
        if (task.getStatus() != null && task.getStatus() == PollConstants.TASK_FINISHED)
        {
            throw new ServiceException("任务已结束，不能再下发");
        }
        PollBatch batch = pollBatchMapper.selectPollBatchById(task.getBatchId());
        if (batch == null)
        {
            throw new ServiceException("届不存在");
        }
        if (batch.getStatus() != null && batch.getStatus() == PollConstants.BATCH_FINISHED)
        {
            throw new ServiceException("届次已结束，不能下发");
        }
        pollGuard.assertNoVotes(taskId);

        if (pollBatchMapper.countUsers(task.getBatchId()) <= 0)
        {
            throw new ServiceException("本届还没有名册，不能下发");
        }
        if (pollBatchMapper.countTargets(task.getBatchId()) <= 0)
        {
            throw new ServiceException("本届还没有测评对象，不能下发");
        }
        if (pollWeightRuleMapper.selectPollWeightRuleList(new PollWeightRule()).size() != 6)
        {
            throw new ServiceException("权重规则不完整（应为 6 行），不能下发");
        }

        List<PollUnmatchedUserVo> unmatched = domainRouter.details(task.getTargetType())
                .selectUnmatchedBenUsers(task.getBatchId());
        if (unmatched != null && !unmatched.isEmpty())
        {
            StringBuilder message = new StringBuilder("以下评议人的单位在本届对象中匹配不到，请先修正单位名称：");
            int limit = Math.min(unmatched.size(), 10);
            for (int i = 0; i < limit; i++)
            {
                PollUnmatchedUserVo user = unmatched.get(i);
                message.append(i == 0 ? "" : "；")
                        .append(user.getGh()).append(" ").append(user.getXm())
                        .append("（").append(user.getSzdw()).append("）");
            }
            if (unmatched.size() > limit)
            {
                message.append("；等共 ").append(unmatched.size()).append(" 人");
            }
            throw new ServiceException(message.toString());
        }

        int total = domainRouter.details(task.getTargetType()).dispatch(taskId);
        pollTaskMapper.updateWeightJson(taskId, buildWeightJson());
        return total;
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int withdraw(Long taskId)
    {
        PollTask task = requireTask(taskId);
        if (task.getArchiveTime() != null)
        {
            throw new ServiceException("任务已归档，不能撤回");
        }
        pollGuard.assertNoVotes(taskId);
        int deleted = domainRouter.details(task.getTargetType()).deleteDetails(taskId);
        pollTaskMapper.clearWeightJson(taskId);
        return deleted;
    }

    @Override
    public List<PollUnsentItem> selectUnsubmitted(Long taskId)
    {
        PollTask task = requireTask(taskId);
        return domainRouter.details(task.getTargetType()).selectUnsubmitted(taskId);
    }

    @Override
    public PollTaskProgressVo progress(Long taskId)
    {
        PollTask task = requireTask(taskId);
        DetailStore details = domainRouter.details(task.getTargetType());
        int total = details.countDetails(taskId);
        int submitted = details.countSubmitted(taskId);
        int resultCount = details.countResults(taskId);

        PollTaskProgressVo vo = new PollTaskProgressVo();
        vo.setTaskId(taskId);
        vo.setTaskName(task.getTaskName());
        vo.setTargetType(task.getTargetType());
        vo.setTotal(total);
        vo.setSubmitted(submitted);
        vo.setResultCount(resultCount);
        vo.setRate(PollDomainSupport.rate(submitted, total));
        vo.setConsistent(submitted == resultCount);
        return vo;
    }

    @Override
    public PollTaskProgressVo reconcile(Long taskId)
    {
        return progress(taskId);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int finish(Long taskId)
    {
        PollTask task = pollTaskMapper.selectPollTaskByIdForUpdate(taskId);
        if (task == null)
        {
            throw new ServiceException("任务不存在");
        }
        if (task.getArchiveTime() != null)
        {
            throw new ServiceException("任务已归档");
        }
        if (task.getStatus() != null && task.getStatus() == PollConstants.TASK_FINISHED)
        {
            throw new ServiceException("任务已结束");
        }

        DetailStore details = domainRouter.details(task.getTargetType());
        ResultStore results = domainRouter.results(task.getTargetType());
        int detailCount = details.countDetails(taskId);
        if (detailCount == 0)
        {
            throw new ServiceException("任务还没有下发明细，不能归档");
        }
        if (StringUtils.isEmpty(task.getWeightJson()))
        {
            throw new ServiceException("任务还没有完成下发（权重未冻结），不能归档");
        }

        int submitted = details.countSubmitted(taskId);
        int resultCount = details.countResults(taskId);
        if (submitted != resultCount)
        {
            throw new ServiceException("对账不通过：已交 " + submitted + " 条，结果 " + resultCount + " 行，不能归档");
        }

        // 1. 成绩快照：聚合 -> 加权总分 -> 域内转实体入库
        Map<Long, Map<String, BigDecimal>> weights = parseWeights(task);
        results.deleteSnapshots(taskId);
        List<ScoreRowVo> rows = results.selectScoreAgg(taskId);
        for (ScoreRowVo row : rows)
        {
            BigDecimal total = ScoreCalculator.total(row, weights.get(row.getDeptType() == null
                    ? null : Long.valueOf(row.getDeptType())));
            row.setTotalScore(total == null ? BigDecimal.ZERO : total);
        }
        results.insertScoreSnapshots(taskId, rows);

        // 2. 分项快照：解析 sub_items_json -> item×等次计数 -> 域内转实体入库
        int itemCount = PollConstants.itemsOf(task.getTargetType()).size();
        results.insertItemSnapshots(taskId, buildItemAggs(results.selectItemRows(taskId), itemCount));

        // 3. 任务归档 + 两任务都结束则届次归档
        pollTaskMapper.finishTask(taskId, currentUser());
        if (pollTaskMapper.selectCurrentTaskByBatch(task.getBatchId()) == null)
        {
            pollBatchMapper.updateBatchStatus(task.getBatchId(), 1);
        }
        return 1;
    }

    // ------------------------------------------------------------------ 分项聚合

    /** targetId × itemNo -> A~E 计数 */
    private List<PollItemAgg> buildItemAggs(List<PollResultItemRow> rows, int itemCount)
    {
        Map<Long, PollItemAgg[]> byTarget = new LinkedHashMap<>();
        for (PollResultItemRow row : rows)
        {
            if (row.getTargetId() == null || StringUtils.isEmpty(row.getSubItemsJson()))
            {
                continue;
            }
            PollItemAgg[] aggs = byTarget.computeIfAbsent(row.getTargetId(), k -> {
                PollItemAgg[] arr = new PollItemAgg[itemCount];
                for (int i = 0; i < itemCount; i++)
                {
                    arr[i] = new PollItemAgg(k, i + 1);
                }
                return arr;
            });
            JSONObject json;
            try
            {
                json = JSON.parseObject(row.getSubItemsJson());
            }
            catch (Exception e)
            {
                continue;
            }
            for (int i = 1; i <= itemCount; i++)
            {
                String level = json.getString("item" + i);
                if (level == null)
                {
                    continue;
                }
                int idx = "ABCDE".indexOf(level.trim().toUpperCase());
                if (idx >= 0)
                {
                    aggs[i - 1].add(idx);
                }
            }
        }
        List<PollItemAgg> list = new ArrayList<>();
        for (PollItemAgg[] arr : byTarget.values())
        {
            for (PollItemAgg agg : arr)
            {
                list.add(agg);
            }
        }
        return list;
    }

    // ------------------------------------------------------------------ 权重

    private Map<Long, Map<String, BigDecimal>> parseWeights(PollTask task)
    {
        Map<Long, Map<String, BigDecimal>> out = new HashMap<>();
        String json = task.getWeightJson();
        if (StringUtils.isNotEmpty(json))
        {
            try
            {
                JSONArray array = JSON.parseArray(json);
                for (int i = 0; i < array.size(); i++)
                {
                    JSONObject node = array.getJSONObject(i);
                    out.computeIfAbsent(node.getLong("deptType"), k -> new HashMap<>())
                            .put(node.getString("identityType"), node.getBigDecimal("weight"));
                }
            }
            catch (Exception ignored)
            {
                // 冻结 JSON 损坏时回退到当前规则
            }
        }
        if (out.isEmpty())
        {
            for (long deptType = 1; deptType <= 2; deptType++)
            {
                Map<String, BigDecimal> map = new HashMap<>();
                for (PollWeightRule rule : pollWeightRuleMapper.selectByDeptType(deptType))
                {
                    map.put(rule.getIdentityType(), rule.getWeight());
                }
                out.put(deptType, map);
            }
        }
        return out;
    }

    private String buildWeightJson()
    {
        List<PollWeightRule> rules = pollWeightRuleMapper.selectPollWeightRuleList(new PollWeightRule());
        StringBuilder sb = new StringBuilder("[");
        for (int i = 0; i < rules.size(); i++)
        {
            PollWeightRule r = rules.get(i);
            if (i > 0)
            {
                sb.append(",");
            }
            sb.append("{\"deptType\":").append(r.getDeptType())
              .append(",\"identityType\":\"").append(r.getIdentityType())
              .append("\",\"weight\":").append(r.getWeight()).append("}");
        }
        return sb.append("]").toString();
    }

    // ------------------------------------------------------------------ 工具

    private PollTask requireTask(Long taskId)
    {
        if (taskId == null)
        {
            throw new ServiceException("缺少任务 id");
        }
        PollTask task = pollTaskMapper.selectPollTaskById(taskId);
        if (task == null)
        {
            throw new ServiceException("任务不存在");
        }
        return task;
    }

    private String typeName(Long targetType)
    {
        TargetType type = TargetType.fromCode(targetType == null ? null : targetType.intValue());
        return type == null ? "未知" : type.getLabel();
    }

    private String currentUser()
    {
        try
        {
            String name = SecurityUtils.getUsername();
            return StringUtils.isEmpty(name) ? "system" : name;
        }
        catch (Exception e)
        {
            return "system";
        }
    }
}