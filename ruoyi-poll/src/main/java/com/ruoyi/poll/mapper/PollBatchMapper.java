package com.ruoyi.poll.mapper;

import java.util.List;

import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;

import com.ruoyi.poll.domain.PollBatch;

@Mapper
public interface PollBatchMapper
{
    List<PollBatch> selectPollBatchList(PollBatch query);

    PollBatch selectPollBatchById(Long id);

    int insertPollBatch(PollBatch batch);

    int updatePollBatch(PollBatch batch);

    /** 届名称是否重复（excludeId 用于修改时排除自己） */
    int countByName(@Param("batchName") String batchName, @Param("excludeId") Long excludeId);

    /** 进行中的届数量（excludeId 用于修改时排除自己） */
    int countRunning(@Param("excludeId") Long excludeId);

    /** 该届任务数 */
    int countTasks(@Param("batchId") Long batchId);

    /** 该届未结束的任务数 */
    int countUnfinishedTasks(@Param("batchId") Long batchId);

    /** 该届名册人数 */
    int countUsers(@Param("batchId") Long batchId);

    /** 该届对象数（班子 + 干部） */
    int countTargets(@Param("batchId") Long batchId);

    /** 该届已有票数（班子 + 干部结果表） */
    int countVotes(@Param("batchId") Long batchId);

    /** 整届复制名册（评议人） */
    int copyUsersFromBatch(@Param("toBatchId") Long toBatchId, @Param("fromBatchId") Long fromBatchId);

    /** 整届复制班子对象 */
    int copyBzTargetsFromBatch(@Param("toBatchId") Long toBatchId, @Param("fromBatchId") Long fromBatchId);

    /** 整届复制干部对象 */
    int copyGbTargetsFromBatch(@Param("toBatchId") Long toBatchId, @Param("fromBatchId") Long fromBatchId);

    /** 删除该届的待办（两套域） */
    int deleteBzDetailsByBatch(@Param("batchId") Long batchId);

    int deleteGbDetailsByBatch(@Param("batchId") Long batchId);

    /** 删除该届的任务 / 名册 / 对象 / 届本身 */
    int deleteTasksByBatch(@Param("batchId") Long batchId);

    int deleteUsersByBatch(@Param("batchId") Long batchId);

    int deleteBzTargetsByBatch(@Param("batchId") Long batchId);

    int deleteGbTargetsByBatch(@Param("batchId") Long batchId);

    int deleteBatch(@Param("batchId") Long batchId);

    /** 更新届状态（任务结束时联动） */
    int updateBatchStatus(@Param("batchId") Long batchId, @Param("status") Integer status);
}
