package com.ruoyi.poll.mapper;

import java.math.BigDecimal;
import java.util.List;

import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;

import com.ruoyi.poll.domain.PollWeightRule;
import com.ruoyi.poll.domain.vo.PollFrozenTaskVo;

/**
 * 权重规则 Mapper（v3.1，poll_weight_rule）
 */
@Mapper
public interface PollWeightRuleMapper
{
    List<PollWeightRule> selectPollWeightRuleList(PollWeightRule rule);

    /** 按单位类型取三条权重（BEN/MID/LEADER） */
    List<PollWeightRule> selectByDeptType(Long deptType);

    /** 按「单位类型 + 身份」取一行（保存时兜底） */
    PollWeightRule selectByDeptAndIdentity(@Param("deptType") Long deptType,
            @Param("identityType") String identityType);

    int insertPollWeightRule(PollWeightRule rule);

    int updatePollWeightRule(PollWeightRule rule);

    /** 只改权重值 */
    int updateWeight(@Param("id") Long id, @Param("weight") BigDecimal weight);

    int deletePollWeightRuleByIds(@Param("ids") Long[] ids);

    /** 已冻结权重的任务（weight_json 非空） */
    List<PollFrozenTaskVo> selectFrozenTasks();
}
