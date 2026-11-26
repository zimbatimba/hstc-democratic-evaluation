package com.ruoyi.poll.service.impl;

import java.math.BigDecimal;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;

import com.alibaba.fastjson2.JSON;
import com.alibaba.fastjson2.JSONArray;
import com.alibaba.fastjson2.JSONObject;
import com.ruoyi.common.exception.ServiceException;
import com.ruoyi.common.utils.StringUtils;
import com.ruoyi.poll.constant.PollConstants;
import com.ruoyi.poll.domain.PollTask;
import com.ruoyi.poll.domain.PollWeightRule;
import com.ruoyi.poll.domain.vo.PollItem;
import com.ruoyi.poll.domain.vo.PollItemAgg;
import com.ruoyi.poll.domain.vo.PollItemScoreRow;
import com.ruoyi.poll.domain.vo.PollItemStatVo;
import com.ruoyi.poll.domain.vo.PollParticipationResultVo;
import com.ruoyi.poll.domain.vo.PollParticipationVo;
import com.ruoyi.poll.domain.vo.PollResultItemRow;
import com.ruoyi.poll.domain.vo.ScoreRowVo;
import com.ruoyi.poll.mapper.PollTaskMapper;
import com.ruoyi.poll.mapper.PollWeightRuleMapper;
import com.ruoyi.poll.service.IPollResultService;
import com.ruoyi.poll.support.ScoreCalculator;
import com.ruoyi.poll.support.domain.PollDomainRouter;
import com.ruoyi.poll.support.domain.PollDomainSupport;
import com.ruoyi.poll.support.domain.ResultStore;

/**
 * 结果统计（M7，v3.1）
 * <p>
 * 已归档读快照，未归档实时聚合；两条路径输出同一套 VO。
 * 双域差异由 ResultStore 承担，本类只依赖窄接口。
 */
@Service
public class PollResultServiceImpl implements IPollResultService
{
    @Autowired
    private PollTaskMapper pollTaskMapper;

    @Autowired
    private PollWeightRuleMapper pollWeightRuleMapper;

    @Autowired
    private PollDomainRouter domainRouter;

    private ResultStore store(PollTask task)
    {
        return domainRouter.results(task.getTargetType());
    }

    @Override
    public List<ScoreRowVo> selectScoreList(Long taskId)
    {
        PollTask task = requireTask(taskId);
        boolean archived = task.getArchiveTime() != null;
        List<ScoreRowVo> rows = archived ? store(task).selectScoreSnapshots(taskId)
                : store(task).selectScoreRows(taskId);
        if (!archived)
        {
            Map<Long, Map<String, BigDecimal>> weights = parseWeights(task);
            for (ScoreRowVo row : rows)
            {
                row.setTotalScore(ScoreCalculator.total(row, weights.get(row.getDeptType() == null
                        ? null : Long.valueOf(row.getDeptType()))));
            }
        }
        ScoreCalculator.rank(rows);
        return rows;
    }

    @Override
    public PollItemStatVo statItems(Long taskId, Long targetId)
    {
        PollTask task = requireTask(taskId);
        if (targetId == null)
        {
            throw new ServiceException("缺少对象 id");
        }
        ResultStore store = store(task);
        List<PollItem> defs = PollConstants.itemsOf(task.getTargetType());
        int itemCount = defs.size();
        boolean archived = task.getArchiveTime() != null;

        PollParticipationVo target = findTarget(store, taskId, targetId);
        int[][] counts = new int[itemCount][5];
        int forms;
        if (archived)
        {
            for (PollItemAgg agg : store.selectItemSnapshots(taskId))
            {
                if (targetId.equals(agg.getTargetId()))
                {
                    applyAgg(counts, agg);
                }
            }
            // 答卷数取成绩快照 votes（= 结果行数），与实时口径一致
            forms = snapshotVotes(store, taskId, targetId);
            if (forms < 0)
            {
                forms = firstItemSum(counts);
            }
        }
        else
        {
            List<PollResultItemRow> rows = store.selectItemRowsByTarget(taskId, targetId);
            for (PollResultItemRow row : rows)
            {
                parseInto(counts, row.getSubItemsJson());
            }
            forms = rows.size();
        }

        PollItemStatVo vo = new PollItemStatVo();
        vo.setTaskId(taskId);
        vo.setTargetId(targetId);
        vo.setMc(target == null ? null : target.getMc());
        vo.setForms(forms);
        vo.setItems(buildItemStats(defs, counts));
        return vo;
    }

    @Override
    public PollParticipationResultVo participation(Long taskId)
    {
        PollTask task = requireTask(taskId);
        List<PollParticipationVo> rows = store(task).selectParticipation(taskId);
        int expected = 0;
        int submitted = 0;
        for (PollParticipationVo row : rows)
        {
            int e = row.getExpected() == null ? 0 : row.getExpected();
            int s = row.getSubmitted() == null ? 0 : row.getSubmitted();
            expected += e;
            submitted += s;
            row.setRate(PollDomainSupport.rate(s, e));
        }
        PollParticipationResultVo.Total total = new PollParticipationResultVo.Total();
        total.setExpected(expected);
        total.setSubmitted(submitted);
        total.setRate(PollDomainSupport.rate(submitted, expected));

        PollParticipationResultVo vo = new PollParticipationResultVo();
        vo.setTaskId(taskId);
        vo.setTotal(total);
        vo.setTargets(rows);
        return vo;
    }

    @Override
    public List<PollItemScoreRow> selectItemScoreRows(Long taskId)
    {
        PollTask task = requireTask(taskId);
        ResultStore store = store(task);
        List<PollItem> defs = PollConstants.itemsOf(task.getTargetType());
        int itemCount = defs.size();
        boolean archived = task.getArchiveTime() != null;

        List<PollParticipationVo> targets = store.selectParticipation(taskId);
        Map<Long, int[][]> byTarget = new LinkedHashMap<>();
        if (archived)
        {
            for (PollItemAgg agg : store.selectItemSnapshots(taskId))
            {
                applyAgg(byTarget.computeIfAbsent(agg.getTargetId(), k -> new int[itemCount][5]), agg);
            }
        }
        else
        {
            for (PollResultItemRow row : store.selectItemRows(taskId))
            {
                parseInto(byTarget.computeIfAbsent(row.getTargetId(), k -> new int[itemCount][5]),
                        row.getSubItemsJson());
            }
        }

        List<PollItemScoreRow> result = new ArrayList<>();
        for (PollParticipationVo target : targets)
        {
            int[][] c = byTarget.getOrDefault(target.getTargetId(), new int[itemCount][5]);
            for (int i = 0; i < itemCount; i++)
            {
                PollItemScoreRow row = new PollItemScoreRow();
                row.setMc(target.getMc());
                row.setSzdw(target.getSzdw());
                row.setItemName(defs.get(i).getName());
                row.setLevelA(c[i][0]);
                row.setLevelB(c[i][1]);
                row.setLevelC(c[i][2]);
                row.setLevelD(c[i][3]);
                row.setLevelE(c[i][4]);
                row.setForms(c[i][0] + c[i][1] + c[i][2] + c[i][3] + c[i][4]);
                result.add(row);
            }
        }
        return result;
    }

    // ------------------------------------------------------------------ 内部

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
                // 冻结 JSON 损坏时回退当前规则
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

    private PollParticipationVo findTarget(ResultStore store, Long taskId, Long targetId)
    {
        for (PollParticipationVo row : store.selectParticipation(taskId))
        {
            if (targetId.equals(row.getTargetId()))
            {
                return row;
            }
        }
        return null;
    }

    /** 归档路径答卷数：成绩快照 votes；找不到返回 -1 */
    private int snapshotVotes(ResultStore store, Long taskId, Long targetId)
    {
        for (ScoreRowVo row : store.selectScoreSnapshots(taskId))
        {
            if (targetId.equals(row.getTargetId()))
            {
                return row.getVotes() == null ? 0 : row.getVotes();
            }
        }
        return -1;
    }

    private void applyAgg(int[][] counts, PollItemAgg agg)
    {
        Integer itemNo = agg.getItemNo();
        if (itemNo == null || itemNo < 1 || itemNo > counts.length)
        {
            return;
        }
        int idx = itemNo - 1;
        counts[idx][0] += agg.getACnt() == null ? 0 : agg.getACnt();
        counts[idx][1] += agg.getBCnt() == null ? 0 : agg.getBCnt();
        counts[idx][2] += agg.getCCnt() == null ? 0 : agg.getCCnt();
        counts[idx][3] += agg.getDCnt() == null ? 0 : agg.getDCnt();
        counts[idx][4] += agg.getECnt() == null ? 0 : agg.getECnt();
    }

    private void parseInto(int[][] counts, String jsonText)
    {
        if (StringUtils.isEmpty(jsonText))
        {
            return;
        }
        JSONObject json;
        try
        {
            json = JSON.parseObject(jsonText);
        }
        catch (Exception e)
        {
            return;
        }
        for (int i = 1; i <= counts.length; i++)
        {
            String level = json.getString("item" + i);
            if (level == null)
            {
                continue;
            }
            int idx = "ABCDE".indexOf(level.trim().toUpperCase());
            if (idx >= 0)
            {
                counts[i - 1][idx]++;
            }
        }
    }

    private int firstItemSum(int[][] counts)
    {
        if (counts.length == 0)
        {
            return 0;
        }
        int[] first = counts[0];
        return first[0] + first[1] + first[2] + first[3] + first[4];
    }

    private List<PollItemStatVo.Item> buildItemStats(List<PollItem> defs, int[][] counts)
    {
        List<PollItemStatVo.Item> items = new ArrayList<>();
        for (int i = 0; i < defs.size(); i++)
        {
            int[] c = counts[i];
            int total = c[0] + c[1] + c[2] + c[3] + c[4];
            PollItemStatVo.Item item = new PollItemStatVo.Item();
            item.setCode(defs.get(i).getCode());
            item.setName(defs.get(i).getName());
            item.setVotes(total);
            List<PollItemStatVo.Level> levels = new ArrayList<>();
            for (int k = 0; k < 5; k++)
            {
                String code = String.valueOf((char) ('A' + k));
                PollItemStatVo.Level lv = new PollItemStatVo.Level();
                lv.setLevel(code);
                lv.setName(PollConstants.levelMap().get(code));
                lv.setVotes(c[k]);
                lv.setRate(PollDomainSupport.rate(c[k], total));
                levels.add(lv);
            }
            item.setLevels(levels);
            items.add(item);
        }
        return items;
    }
}