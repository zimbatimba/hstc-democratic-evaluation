package com.ruoyi.poll.mapper;

import java.util.List;
import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;
import com.ruoyi.poll.domain.PollTask;

/**
 * 测评任务Mapper接口
 *
 * @author ruoyi
 * @since 2026-10-30
 */
@Mapper
public interface PollTaskMapper
{
    PollTask selectPollTaskById(Long id);

    List<PollTask> selectPollTaskList(PollTask pollTask);

    /**
     * 取某类对象「当前正在跑」的那一届任务（status=0，最新一条）
     */
    PollTask selectCurrentTask(@Param("targetType") Long targetType);

    int insertPollTask(PollTask pollTask);

    int updatePollTask(PollTask pollTask);

    int deletePollTaskByIds(@Param("ids") Long[] ids);
    /** 冻结本版权重规则 */
    int updateWeightJson(@Param("id") Long id, @Param("weightJson") String weightJson);

    /** 某届某类型是否已有任务（一届只有班子/干部两个） */
    PollTask selectByBatchAndType(@Param("batchId") Long batchId, @Param("targetType") Long targetType);
    /** 某届的全部任务 */
    List<PollTask> selectPollTaskListByBatch(@Param("batchId") Long batchId);
    /** 某届是否还有进行中的任务 */
    PollTask selectCurrentTaskByBatch(@Param("batchId") Long batchId);

    /** 归档时锁任务行，防并发重复归档 */
    PollTask selectPollTaskByIdForUpdate(@Param("id") Long id);

    /** 结束并归档：status=1 + archive_time + archive_by */
    int finishTask(@Param("id") Long id, @Param("archiveBy") String archiveBy);

    /** 撤回下发时清空冻结权重，解锁后续修改 */
    int clearWeightJson(@Param("id") Long id);
}