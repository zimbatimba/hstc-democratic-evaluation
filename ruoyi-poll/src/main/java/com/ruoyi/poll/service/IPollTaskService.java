package com.ruoyi.poll.service;

import java.util.List;

import com.ruoyi.poll.domain.PollTask;
import com.ruoyi.poll.domain.vo.PollTaskProgressVo;
import com.ruoyi.poll.domain.vo.PollUnsentItem;

/**
 * 任务与下发（M5，v3.1）
 */
public interface IPollTaskService
{
    List<PollTask> selectPollTaskList(PollTask pollTask);

    PollTask selectPollTaskById(Long id);

    PollTask selectCurrentTask(Long targetType);

    int insertPollTask(PollTask pollTask);

    int updatePollTask(PollTask pollTask);

    int deletePollTaskByIds(Long[] ids);

    /** 下发：算矩阵、写明细、冻结权重 */
    int dispatch(Long taskId);

    /** 撤回下发：仅无票；清明细、清冻结权重 */
    int withdraw(Long taskId);

    List<PollUnsentItem> selectUnsubmitted(Long taskId);

    /** 进度：应评/已交/结果/完成率 */
    PollTaskProgressVo progress(Long taskId);

    /** 对账：submitted == resultCount */
    PollTaskProgressVo reconcile(Long taskId);

    /** 结束并归档：写两张快照 + archive_time */
    int finish(Long taskId);
}