package com.ruoyi.poll.domain;

import java.math.BigDecimal;
import java.util.Date;

/**
 * 班子成绩快照 poll_bz_score_snapshot（v3.1，只增不改）
 */
public class PollBzScoreSnapshot
{
    private Long id;
    private Long taskId;
    private Long targetId;
    private Integer deptType;
    private Integer votes;
    private Integer benVotes;
    private Integer midVotes;
    private Integer leaderVotes;
    private BigDecimal benAvg;
    private BigDecimal midAvg;
    private BigDecimal leaderAvg;
    private BigDecimal totalScore;
    private Date createTime;

    public Long getId() { return id; }
    public void setId(Long id) { this.id = id; }
    public Long getTaskId() { return taskId; }
    public void setTaskId(Long taskId) { this.taskId = taskId; }
    public Long getTargetId() { return targetId; }
    public void setTargetId(Long targetId) { this.targetId = targetId; }
    public Integer getDeptType() { return deptType; }
    public void setDeptType(Integer deptType) { this.deptType = deptType; }
    public Integer getVotes() { return votes; }
    public void setVotes(Integer votes) { this.votes = votes; }
    public Integer getBenVotes() { return benVotes; }
    public void setBenVotes(Integer benVotes) { this.benVotes = benVotes; }
    public Integer getMidVotes() { return midVotes; }
    public void setMidVotes(Integer midVotes) { this.midVotes = midVotes; }
    public Integer getLeaderVotes() { return leaderVotes; }
    public void setLeaderVotes(Integer leaderVotes) { this.leaderVotes = leaderVotes; }
    public BigDecimal getBenAvg() { return benAvg; }
    public void setBenAvg(BigDecimal benAvg) { this.benAvg = benAvg; }
    public BigDecimal getMidAvg() { return midAvg; }
    public void setMidAvg(BigDecimal midAvg) { this.midAvg = midAvg; }
    public BigDecimal getLeaderAvg() { return leaderAvg; }
    public void setLeaderAvg(BigDecimal leaderAvg) { this.leaderAvg = leaderAvg; }
    public BigDecimal getTotalScore() { return totalScore; }
    public void setTotalScore(BigDecimal totalScore) { this.totalScore = totalScore; }
    public Date getCreateTime() { return createTime; }
    public void setCreateTime(Date createTime) { this.createTime = createTime; }
}
