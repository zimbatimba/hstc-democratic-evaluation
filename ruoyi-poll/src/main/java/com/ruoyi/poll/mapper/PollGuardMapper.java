package com.ruoyi.poll.mapper;

import org.apache.ibatis.annotations.Param;

/**
 * 生命周期守卫查询（只读）
 * <p>
 * 只做存在性/计数，不返回业务对象；SQL 见 mapper/poll/PollGuardMapper.xml。
 *
 * @author ruoyi
 */
public interface PollGuardMapper
{
    /**
     * 该届是否已经下发：任一班次/干部 detail 存在即 1，否则 0。
     */
    int hasDispatched(@Param("batchId") Long batchId);

    /**
     * 任务下已有的票数（班子 + 干部结果表合计）。
     */
    int countVotes(@Param("taskId") Long taskId);
}
