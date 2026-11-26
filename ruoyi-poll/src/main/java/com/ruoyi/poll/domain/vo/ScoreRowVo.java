package com.ruoyi.poll.domain.vo;

import java.math.BigDecimal;

import com.ruoyi.common.annotation.Excel;

/**
 * 结果统计行（班子 / 干部共用）
 * <p>
 * 一行 = 一个测评对象的票数与得分。实时聚合与归档快照都转成这个结构，
 * 前端只认这一套字段，不关心数据来自 result 还是 snapshot。
 *
 * @author ruoyi
 */
public class ScoreRowVo
{
    /** 对象 id（bigint 代理键） */
    private Long targetId;

    /** 对象名称（班子名 / 干部姓名） */
    @Excel(name = "测评对象")
    private String mc;

    /** 所在单位 */
    @Excel(name = "所在单位")
    private String szdw;

    /** 单位类型：1 教学科研 / 2 党政教辅 */
    @Excel(name = "单位类型", readConverterExp = "1=教学科研,2=党政教辅")
    private Integer deptType;

    /** 总票数 */
    @Excel(name = "总票数")
    private Integer votes;

    /** 本单位票数 */
    @Excel(name = "本单位票数")
    private Integer benVotes;

    /** 中层票数 */
    @Excel(name = "中层票数")
    private Integer midVotes;

    /** 校领导票数 */
    @Excel(name = "校领导票数")
    private Integer leaderVotes;

    /** 本单位均分 */
    @Excel(name = "本单位均分")
    private BigDecimal benAvg;

    /** 中层均分 */
    @Excel(name = "中层均分")
    private BigDecimal midAvg;

    /** 校领导均分 */
    @Excel(name = "校领导均分")
    private BigDecimal leaderAvg;

    /** 加权总分（保留 2 位；无有效票为 null） */
    @Excel(name = "总分")
    private BigDecimal totalScore;

    /** 排名（同分并列；无有效票为 null） */
    @Excel(name = "排名")
    private Integer rank;

    /** 某来源票数 0 < n < 5，报表标“样本不足” */
    private Boolean sampleInsufficient;

    /** 一票都没有，标“无有效评价”，不参与排名 */
    private Boolean noVote;

    public Long getTargetId()
    {
        return targetId;
    }

    public void setTargetId(Long targetId)
    {
        this.targetId = targetId;
    }

    public String getMc()
    {
        return mc;
    }

    public void setMc(String mc)
    {
        this.mc = mc;
    }

    public String getSzdw()
    {
        return szdw;
    }

    public void setSzdw(String szdw)
    {
        this.szdw = szdw;
    }

    public Integer getDeptType()
    {
        return deptType;
    }

    public void setDeptType(Integer deptType)
    {
        this.deptType = deptType;
    }

    public Integer getVotes()
    {
        return votes;
    }

    public void setVotes(Integer votes)
    {
        this.votes = votes;
    }

    public Integer getBenVotes()
    {
        return benVotes;
    }

    public void setBenVotes(Integer benVotes)
    {
        this.benVotes = benVotes;
    }

    public Integer getMidVotes()
    {
        return midVotes;
    }

    public void setMidVotes(Integer midVotes)
    {
        this.midVotes = midVotes;
    }

    public Integer getLeaderVotes()
    {
        return leaderVotes;
    }

    public void setLeaderVotes(Integer leaderVotes)
    {
        this.leaderVotes = leaderVotes;
    }

    public BigDecimal getBenAvg()
    {
        return benAvg;
    }

    public void setBenAvg(BigDecimal benAvg)
    {
        this.benAvg = benAvg;
    }

    public BigDecimal getMidAvg()
    {
        return midAvg;
    }

    public void setMidAvg(BigDecimal midAvg)
    {
        this.midAvg = midAvg;
    }

    public BigDecimal getLeaderAvg()
    {
        return leaderAvg;
    }

    public void setLeaderAvg(BigDecimal leaderAvg)
    {
        this.leaderAvg = leaderAvg;
    }

    public BigDecimal getTotalScore()
    {
        return totalScore;
    }

    public void setTotalScore(BigDecimal totalScore)
    {
        this.totalScore = totalScore;
    }

    public Integer getRank()
    {
        return rank;
    }

    public void setRank(Integer rank)
    {
        this.rank = rank;
    }

    public Boolean getSampleInsufficient()
    {
        return sampleInsufficient;
    }

    public void setSampleInsufficient(Boolean sampleInsufficient)
    {
        this.sampleInsufficient = sampleInsufficient;
    }

    public Boolean getNoVote()
    {
        return noVote;
    }

    public void setNoVote(Boolean noVote)
    {
        this.noVote = noVote;
    }
}
