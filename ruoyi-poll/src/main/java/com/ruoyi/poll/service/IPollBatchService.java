package com.ruoyi.poll.service;

import java.util.List;

import com.ruoyi.poll.domain.PollBatch;

public interface IPollBatchService
{
    List<PollBatch> selectPollBatchList(PollBatch query);

    PollBatch selectPollBatchById(Long id);

    int insertPollBatch(PollBatch batch);

    int updatePollBatch(PollBatch batch);

    /** 结束届：两个任务都结束后才允许 */
    int finishBatch(Long batchId);

    /** 从上一届整份复制名册（评议人 + 班子对象 + 干部对象） */
    String copyRoster(Long batchId, Long fromBatchId);

    /** 删除届（连同任务和名册；有票则拒绝） */
    int deleteBatch(Long batchId);
}
