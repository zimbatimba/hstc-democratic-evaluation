package com.ruoyi.poll.service.impl;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.util.List;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;

import com.ruoyi.common.exception.ServiceException;
import com.ruoyi.common.utils.StringUtils;
import com.ruoyi.poll.domain.vo.PollArchiveTargetRow;
import com.ruoyi.poll.domain.vo.PollArchiveUserRow;
import com.ruoyi.poll.domain.vo.ScoreRowVo;
import com.ruoyi.poll.mapper.PollArchiveMapper;
import com.ruoyi.poll.service.IPollArchiveQueryService;
import com.ruoyi.poll.service.IPollResultService;

/**
 * 档案查询（M8，v3.1）
 * <p>
 * 已归档读快照；未归档回退实时聚合。班子只能当前届，干部可按 gh 跨届。
 */
@Service
public class PollArchiveQueryServiceImpl implements IPollArchiveQueryService
{
    @Autowired
    private PollArchiveMapper pollArchiveMapper;

    @Autowired
    private IPollResultService pollResultService;

    @Override
    public List<PollArchiveUserRow> userHistory(String gh)
    {
        if (StringUtils.isEmpty(gh))
        {
            throw new ServiceException("缺少工号");
        }
        List<PollArchiveUserRow> rows = pollArchiveMapper.selectUserHistory(gh.trim());
        for (PollArchiveUserRow row : rows)
        {
            int expected = row.getExpected() == null ? 0 : row.getExpected();
            int submitted = row.getSubmitted() == null ? 0 : row.getSubmitted();
            row.setRate(expected == 0 ? BigDecimal.ZERO
                    : BigDecimal.valueOf(submitted * 100L).divide(BigDecimal.valueOf(expected), 2, RoundingMode.HALF_UP));
        }
        return rows;
    }

    @Override
    public List<PollArchiveTargetRow> gbTargetHistory(String gh)
    {
        if (StringUtils.isEmpty(gh))
        {
            throw new ServiceException("缺少工号");
        }
        List<PollArchiveTargetRow> rows = pollArchiveMapper.selectGbTargetHistory(gh.trim());
        fillLiveIfMissing(rows);
        return rows;
    }

    @Override
    public List<PollArchiveTargetRow> bzTargetHistory(Long targetId, Long batchId)
    {
        if (targetId == null || batchId == null)
        {
            throw new ServiceException("缺少对象或届参数");
        }
        List<PollArchiveTargetRow> rows = pollArchiveMapper.selectBzTargetHistory(targetId, batchId);
        fillLiveIfMissing(rows);
        return rows;
    }

    /**
     * 快照缺失（任务未归档）时，用实时结果补票数与总分。
     */
    private void fillLiveIfMissing(List<PollArchiveTargetRow> rows)
    {
        for (PollArchiveTargetRow row : rows)
        {
            if (row.getTotalScore() != null || row.getTaskId() == null)
            {
                continue;
            }
            List<ScoreRowVo> scores = pollResultService.selectScoreList(row.getTaskId());
            for (ScoreRowVo score : scores)
            {
                if (row.getTargetId() != null && row.getTargetId().equals(score.getTargetId()))
                {
                    row.setVotes(score.getVotes());
                    row.setTotalScore(score.getTotalScore());
                    break;
                }
            }
        }
    }
}
