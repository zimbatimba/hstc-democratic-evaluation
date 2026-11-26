package com.ruoyi.poll.service;

import java.util.List;

import com.ruoyi.poll.domain.PollWeightRule;
import com.ruoyi.poll.domain.vo.PollFrozenTaskVo;
import com.ruoyi.poll.domain.vo.PollFrozenWeightVo;

/**
 * 权重规则（M4，v3.1）
 */
public interface IPollWeightService
{
    List<PollWeightRule> selectWeightList();

    /** 批量保存 6 行，校验每个单位类型权重和 = 1.00 */
    String saveWeights(List<PollWeightRule> rules);

    /** 查看某个任务冻结的权重 */
    PollFrozenWeightVo selectFrozen(Long taskId);

    /** 已冻结权重的任务（页面任务下拉） */
    List<PollFrozenTaskVo> selectFrozenTasks();
}
