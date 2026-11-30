package com.ruoyi.poll.support;

import static org.assertj.core.api.Assertions.assertThat;

import java.math.BigDecimal;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;

import com.ruoyi.poll.domain.vo.ScoreRowVo;

/**
 * 算分与排名单元测试（不依赖数据库）
 * <p>
 * 覆盖：三来源加权、零票来源权重归一、全零票返回 null、
 * 并列排名、无票对象不参与排名、样本不足判定。
 */
class ScoreCalculatorTest
{
    private static Map<String, BigDecimal> weights(String ben, String mid, String leader)
    {
        Map<String, BigDecimal> map = new LinkedHashMap<>();
        map.put("BEN", new BigDecimal(ben));
        map.put("MID", new BigDecimal(mid));
        map.put("LEADER", new BigDecimal(leader));
        return map;
    }

    private static ScoreRowVo row(Long id, String total, int votes, int benVotes, int midVotes, int leaderVotes)
    {
        ScoreRowVo row = new ScoreRowVo();
        row.setTargetId(id);
        row.setTotalScore(total == null ? null : new BigDecimal(total));
        row.setVotes(votes);
        row.setBenVotes(benVotes);
        row.setMidVotes(midVotes);
        row.setLeaderVotes(leaderVotes);
        return row;
    }

    @Test
    @DisplayName("三个来源都有票：按权重加权，保留 2 位")
    void totalAllSources()
    {
        // 0.8*0.4 + 0.6*0.2 + 1.0*0.4 = 0.32+0.12+0.40 = 0.84
        ScoreRowVo row = row(1L, null, 30, 10, 10, 10);
        row.setBenAvg(new BigDecimal("0.80"));
        row.setMidAvg(new BigDecimal("0.60"));
        row.setLeaderAvg(new BigDecimal("1.00"));

        BigDecimal total = ScoreCalculator.total(row, weights("0.4", "0.2", "0.4"));
        assertThat(total).isEqualByComparingTo("0.84");
    }

    @Test
    @DisplayName("零票来源不参与，权重自动归一")
    void totalZeroVoteSourceNormalized()
    {
        // BEN 0 票；MID 0.6*30 + LEADER 0.9*40，权重和 70 → (18+36)/70 = 0.7714 → 0.77
        ScoreRowVo row = row(1L, null, 20, 0, 10, 10);
        row.setBenAvg(null);
        row.setMidAvg(new BigDecimal("0.60"));
        row.setLeaderAvg(new BigDecimal("0.90"));

        BigDecimal total = ScoreCalculator.total(row, weights("0.4", "0.3", "0.4"));
        assertThat(total).isEqualByComparingTo("0.77");
    }

    @Test
    @DisplayName("一票都没有：返回 null，不返回 0")
    void totalNoVotesReturnsNull()
    {
        ScoreRowVo row = row(1L, null, 0, 0, 0, 0);
        row.setBenAvg(null);
        row.setMidAvg(null);
        row.setLeaderAvg(null);

        assertThat(ScoreCalculator.total(row, weights("0.4", "0.2", "0.4"))).isNull();
    }

    @Test
    @DisplayName("权重缺失或全为 0：返回 null")
    void totalNoUsableWeightReturnsNull()
    {
        ScoreRowVo row = row(1L, null, 10, 10, 0, 0);
        row.setBenAvg(new BigDecimal("0.8"));

        assertThat(ScoreCalculator.total(row, weights("0", "0", "0"))).isNull();
        assertThat(ScoreCalculator.total(row, null)).isNull();
    }

    @Test
    @DisplayName("排名：降序 + 同分并列 + 后续名次跳过（1,2,2,4）")
    void rankWithTies()
    {
        List<ScoreRowVo> rows = new ArrayList<>(Arrays.asList(
                row(1L, "0.90", 10, 10, 0, 0),
                row(2L, "0.80", 10, 10, 0, 0),
                row(3L, "0.80", 10, 10, 0, 0),
                row(4L, "0.70", 10, 10, 0, 0)));

        ScoreCalculator.rank(rows);

        assertThat(rows.get(0).getRank()).isEqualTo(1);
        assertThat(rows.get(1).getRank()).isEqualTo(2);
        assertThat(rows.get(2).getRank()).isEqualTo(2);
        assertThat(rows.get(3).getRank()).isEqualTo(4);
    }

    @Test
    @DisplayName("零票对象：标 noVote、不给名次、不参与排名")
    void rankExcludesNoVoteTargets()
    {
        List<ScoreRowVo> rows = new ArrayList<>(Arrays.asList(
                row(1L, "0.90", 10, 10, 0, 0),
                row(2L, "0.00", 0, 0, 0, 0),
                row(3L, "0.80", 10, 10, 0, 0)));

        ScoreCalculator.rank(rows);

        assertThat(rows.get(1).getNoVote()).isTrue();
        assertThat(rows.get(1).getRank()).isNull();
        assertThat(rows.get(0).getRank()).isEqualTo(1);
        assertThat(rows.get(2).getRank()).isEqualTo(2);
    }

    @Test
    @DisplayName("样本不足：0 < 来源票数 < 5 才标注")
    void sampleInsufficient()
    {
        assertThat(ScoreCalculator.sampleInsufficient(row(1L, "0.8", 4, 4, 0, 0))).isTrue();
        assertThat(ScoreCalculator.sampleInsufficient(row(1L, "0.8", 5, 5, 0, 0))).isFalse();
        assertThat(ScoreCalculator.sampleInsufficient(row(1L, "0.8", 0, 0, 0, 0))).isFalse();
    }

    @Test
    @DisplayName("等次折算：A~E 对应 1.0~0.2，非法返回 null")
    void scoreOfLevel()
    {
        assertThat(ScoreCalculator.scoreOf("A")).isEqualByComparingTo("1.0");
        assertThat(ScoreCalculator.scoreOf("E")).isEqualByComparingTo("0.2");
        assertThat(ScoreCalculator.scoreOf("X")).isNull();
        assertThat(ScoreCalculator.scoreOf("")).isNull();
    }
}
