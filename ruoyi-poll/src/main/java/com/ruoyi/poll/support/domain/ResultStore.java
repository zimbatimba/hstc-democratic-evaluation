package com.ruoyi.poll.support.domain;

import java.util.List;

import com.ruoyi.poll.domain.vo.PollItemAgg;
import com.ruoyi.poll.domain.vo.PollParticipationVo;
import com.ruoyi.poll.domain.vo.PollResultItemRow;
import com.ruoyi.poll.domain.vo.ScoreRowVo;

/**
 * 结果与快照仓储（双域窄接口）
 * <p>
 * 实时聚合、归档快照读写、参评率。
 */
public interface ResultStore
{
    /** 实时得分行（未归档） */
    List<ScoreRowVo> selectScoreRows(Long taskId);

    /** 归档快照得分行（已归档） */
    List<ScoreRowVo> selectScoreSnapshots(Long taskId);

    /** 归档时用于生成快照的聚合行 */
    List<ScoreRowVo> selectScoreAgg(Long taskId);

    List<PollResultItemRow> selectItemRows(Long taskId);

    List<PollResultItemRow> selectItemRowsByTarget(Long taskId, Long targetId);

    /** 归档后的分项快照（统一结构） */
    List<PollItemAgg> selectItemSnapshots(Long taskId);

    List<PollParticipationVo> selectParticipation(Long taskId);

    /** 删除该任务的成绩快照与分项快照 */
    int deleteSnapshots(Long taskId);

    int insertScoreSnapshots(Long taskId, List<ScoreRowVo> rows);

    int insertItemSnapshots(Long taskId, List<PollItemAgg> items);
}