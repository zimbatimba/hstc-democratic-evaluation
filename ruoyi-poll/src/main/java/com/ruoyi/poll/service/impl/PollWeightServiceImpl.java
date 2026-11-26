package com.ruoyi.poll.service.impl;

import java.math.BigDecimal;
import java.math.RoundingMode;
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
import com.ruoyi.common.utils.StringUtils;
import com.ruoyi.poll.constant.PollEnums.Identity;
import com.ruoyi.poll.domain.PollTask;
import com.ruoyi.poll.domain.PollWeightRule;
import com.ruoyi.poll.domain.vo.PollFrozenTaskVo;
import com.ruoyi.poll.domain.vo.PollFrozenWeightVo;
import com.ruoyi.poll.mapper.PollTaskMapper;
import com.ruoyi.poll.mapper.PollWeightRuleMapper;
import com.ruoyi.poll.service.IPollWeightService;

/**
 * 权重规则（M4，v3.1）
 * <p>
 * 规则：
 * 1) 两套单位类型 × 三个身份 = 6 行；
 * 2) 每个 dept_type 的 BEN + MID + LEADER 必须 = 1.00（容差 0.001）；
 * 3) 权重 ∈ (0, 1]；
 * 4) 已下发任务读 weight_json，改规则只影响后续任务。
 */
@Service
public class PollWeightServiceImpl implements IPollWeightService
{
    private static final BigDecimal ONE = BigDecimal.ONE;
    private static final BigDecimal TOLERANCE = new BigDecimal("0.001");

    @Autowired
    private PollWeightRuleMapper pollWeightRuleMapper;

    @Autowired
    private PollTaskMapper pollTaskMapper;

    @Override
    public List<PollWeightRule> selectWeightList()
    {
        return pollWeightRuleMapper.selectPollWeightRuleList(new PollWeightRule());
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public String saveWeights(List<PollWeightRule> rules)
    {
        if (rules == null || rules.size() != 6)
        {
            throw new ServiceException("权重必须一次保存 6 行（2 个单位类型 × 3 个身份）");
        }

        Map<String, PollWeightRule> indexed = new HashMap<>();
        for (PollWeightRule rule : rules)
        {
            Long deptType = rule.getDeptType();
            String identity = rule.getIdentityType() == null ? null : rule.getIdentityType().trim().toUpperCase();
            if (deptType == null || (deptType.longValue() != 1L && deptType.longValue() != 2L))
            {
                throw new ServiceException("单位类型只能是 1（教学科研）或 2（党政教辅）");
            }
            if (Identity.fromCode(identity) == null)
            {
                throw new ServiceException("评价主体只能是 BEN/MID/LEADER");
            }
            if (rule.getWeight() == null
                    || rule.getWeight().signum() <= 0
                    || rule.getWeight().compareTo(ONE) > 0)
            {
                throw new ServiceException("权重必须在 (0, 1] 之间：" + deptType + "/" + identity);
            }
            String key = deptType + "-" + identity;
            if (indexed.put(key, rule) != null)
            {
                throw new ServiceException("权重行重复：" + deptType + "/" + identity);
            }
            rule.setIdentityType(identity);
            rule.setWeight(rule.getWeight().setScale(2, RoundingMode.HALF_UP));
        }

        // 6 个组合必须齐全
        for (long deptType = 1; deptType <= 2; deptType++)
        {
            BigDecimal sum = BigDecimal.ZERO;
            for (Identity identity : Identity.values())
            {
                PollWeightRule rule = indexed.get(deptType + "-" + identity.getCode());
                if (rule == null)
                {
                    throw new ServiceException("缺少权重行：" + deptType + "/" + identity.getCode());
                }
                sum = sum.add(rule.getWeight());
            }
            if (sum.subtract(ONE).abs().compareTo(TOLERANCE) > 0)
            {
                throw new ServiceException((deptType == 1 ? "教学科研" : "党政教辅")
                        + " 三项权重之和必须等于 1.00，当前 " + sum.setScale(2, RoundingMode.HALF_UP));
            }
        }

        for (PollWeightRule rule : rules)
        {
            if (rule.getId() == null)
            {
                PollWeightRule exists = pollWeightRuleMapper.selectByDeptAndIdentity(
                        rule.getDeptType(), rule.getIdentityType());
                if (exists != null)
                {
                    rule.setId(exists.getId());
                }
            }
            if (rule.getId() == null)
            {
                pollWeightRuleMapper.insertPollWeightRule(rule);
            }
            else
            {
                pollWeightRuleMapper.updateWeight(rule.getId(), rule.getWeight());
            }
        }

        int frozen = pollWeightRuleMapper.selectFrozenTasks().size();
        String msg = "保存成功";
        if (frozen > 0)
        {
            msg += "；已有 " + frozen + " 个任务冻结权重，继续按冻结值计算，新规则只影响后续任务";
        }
        return msg;
    }

    @Override
    public PollFrozenWeightVo selectFrozen(Long taskId)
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

        PollFrozenWeightVo vo = new PollFrozenWeightVo();
        vo.setTaskId(task.getId());
        vo.setBatchId(task.getBatchId());
        vo.setTargetType(task.getTargetType());
        vo.setStatus(task.getStatus());

        String json = task.getWeightJson();
        if (StringUtils.isNotEmpty(json))
        {
            try
            {
                JSONArray array = JSON.parseArray(json);
                for (int i = 0; i < array.size(); i++)
                {
                    JSONObject node = array.getJSONObject(i);
                    PollFrozenWeightVo.Item item = new PollFrozenWeightVo.Item();
                    item.setDeptType(node.getLong("deptType"));
                    item.setIdentityType(node.getString("identityType"));
                    item.setWeight(node.getBigDecimal("weight"));
                    vo.getWeights().add(item);
                }
            }
            catch (Exception e)
            {
                throw new ServiceException("任务冻结的权重 JSON 无法解析");
            }
        }
        return vo;
    }

    @Override
    public List<PollFrozenTaskVo> selectFrozenTasks()
    {
        return pollWeightRuleMapper.selectFrozenTasks();
    }
}
