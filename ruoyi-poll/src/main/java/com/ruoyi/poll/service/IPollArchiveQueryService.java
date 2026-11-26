package com.ruoyi.poll.service;

import java.util.List;

import com.ruoyi.poll.domain.vo.PollArchiveTargetRow;
import com.ruoyi.poll.domain.vo.PollArchiveUserRow;

/**
 * 档案查询（M8，只读）
 */
public interface IPollArchiveQueryService
{
    List<PollArchiveUserRow> userHistory(String gh);

    List<PollArchiveTargetRow> gbTargetHistory(String gh);

    List<PollArchiveTargetRow> bzTargetHistory(Long targetId, Long batchId);
}
