package com.ruoyi.poll.support;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import com.ruoyi.poll.constant.PollConstants;
import com.ruoyi.poll.constant.PollEnums.Identity;
import com.ruoyi.poll.domain.vo.ScoreRowVo;

/**
 * 测评算分器（纯函数，无数据库依赖）
 * <p>
 * 规则见 BUSINESS-RULES §5：
 * 1) 单票折算只作用于总体评价；
 * 2) 按 BEN / MID / LEADER 三来源分别求平均；
 * 3) 总分 = Σ(来源均分 × 权重) / Σ(有效来源权重)，零票来源不参与、权重自动归一；
 * 4) 总分保留 2 位（HALF_UP），无任何有效票返回 null，不返回 0。
 *
 * @author ruoyi
 */
public final class ScoreCalculator
{
    /** 样本不足阈值：某来源 0 < 票数 < 5 时报表标注 */
    public static final int SAMPLE_THRESHOLD = 5;

    private ScoreCalculator()
    {
    }

    /**
     * 等次折算分：A=1.0 / B=0.8 / C=0.6 / D=0.4 / E=0.2，非法等次返回 null。
     */
    public static BigDecimal scoreOf(String level)
    {
        if (level == null || level.trim().isEmpty())
        {
            return null;
        }
        return PollConstants.scoreMap().get(level.trim().toUpperCase());
    }

    /**
     * 三来源加权总分。
     *
     * @param weights 身份 -> 权重（来自任务冻结的 weight_json）
     * @param avgs    身份 -> 来源均分（null 表示该来源零票）
     * @param votes   身份 -> 来源票数
     * @return 保留 2 位的总分；没有任何有效来源时返回 null
     */
    public static BigDecimal total(Map<String, BigDecimal> weights,
            Map<String, BigDecimal> avgs, Map<String, Integer> votes)
    {
        if (weights == null || avgs == null)
        {
            return null;
        }
        BigDecimal weightedSum = BigDecimal.ZERO;
        BigDecimal weightSum = BigDecimal.ZERO;
        for (Identity identity : Identity.values())
        {
            BigDecimal avg = avgs.get(identity.getCode());
            Integer vote = votes == null ? null : votes.get(identity.getCode());
            BigDecimal weight = weights.get(identity.getCode());
            // 只对「有票、有均分、有权重」的来源加权；缺一项就跳过，权重自动归一
            if (avg == null || vote == null || vote <= 0 || weight == null || weight.signum() <= 0)
            {
                continue;
            }
            weightedSum = weightedSum.add(avg.multiply(weight));
            weightSum = weightSum.add(weight);
        }
        if (weightSum.signum() == 0)
        {
            return null;
        }
        return weightedSum.divide(weightSum, 2, RoundingMode.HALF_UP);
    }

    /**
     * 用结果行直接算总分，字段取自 {@link ScoreRowVo}。
     */
    public static BigDecimal total(ScoreRowVo row, Map<String, BigDecimal> weights)
    {
        if (row == null)
        {
            return null;
        }
        Map<String, BigDecimal> avgs = new LinkedHashMap<>();
        avgs.put(Identity.BEN.getCode(), row.getBenAvg());
        avgs.put(Identity.MID.getCode(), row.getMidAvg());
        avgs.put(Identity.LEADER.getCode(), row.getLeaderAvg());

        Map<String, Integer> votes = new LinkedHashMap<>();
        votes.put(Identity.BEN.getCode(), row.getBenVotes());
        votes.put(Identity.MID.getCode(), row.getMidVotes());
        votes.put(Identity.LEADER.getCode(), row.getLeaderVotes());
        return total(weights, avgs, votes);
    }

    /**
     * 样本不足：任意来源票数在 (0, 5) 之间。
     * 零票来源属于「该来源没有票」，由权重归一处理，不算样本不足。
     */
    public static boolean sampleInsufficient(ScoreRowVo row)
    {
        if (row == null)
        {
            return false;
        }
        return lowSample(row.getBenVotes())
                || lowSample(row.getMidVotes())
                || lowSample(row.getLeaderVotes());
    }

    private static boolean lowSample(Integer votes)
    {
        return votes != null && votes > 0 && votes < SAMPLE_THRESHOLD;
    }

    /**
     * 就地排名：按总分降序，同分并列、后续名次跳过（1,2,2,4）；无有效票不参与排名。
     * 同时回填 noVote / sampleInsufficient。
     */
    public static void rank(List<ScoreRowVo> rows)
    {
        if (rows == null || rows.isEmpty())
        {
            return;
        }
        List<ScoreRowVo> ranked = new ArrayList<>();
        for (ScoreRowVo row : rows)
        {
            int votes = row.getVotes() == null ? 0 : row.getVotes();
            boolean noVote = row.getTotalScore() == null || votes == 0;
            row.setNoVote(noVote);
            row.setRank(null);
            row.setSampleInsufficient(sampleInsufficient(row));
            if (!noVote)
            {
                ranked.add(row);
            }
        }
        ranked.sort(Comparator.comparing(ScoreRowVo::getTotalScore).reversed());

        BigDecimal previous = null;
        int previousRank = 0;
        for (int i = 0; i < ranked.size(); i++)
        {
            ScoreRowVo row = ranked.get(i);
            if (previous == null || row.getTotalScore().compareTo(previous) != 0)
            {
                previousRank = i + 1;
            }
            row.setRank(previousRank);
            previous = row.getTotalScore();
        }
    }
}
