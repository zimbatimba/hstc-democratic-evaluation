package com.ruoyi.poll.service;

import java.util.List;

import com.ruoyi.poll.domain.vo.PollItemScoreRow;
import com.ruoyi.poll.domain.vo.PollItemStatVo;
import com.ruoyi.poll.domain.vo.PollParticipationResultVo;
import com.ruoyi.poll.domain.vo.ScoreRowVo;

/**
 * 结果统计（M7，v3.1）：实时/快照两条路径
 */
public interface IPollResultService
{
    /** 得分列表：排名、样本不足、无有效评价 */
    List<ScoreRowVo> selectScoreList(Long taskId);

    /** 某对象分项统计 */
    PollItemStatVo statItems(Long taskId, Long targetId);

    /** 参评率：对象维度 + 整体 */
    PollParticipationResultVo participation(Long taskId);

    /** 分项长表（导出用） */
    List<PollItemScoreRow> selectItemScoreRows(Long taskId);
}
