package com.ruoyi.poll.domain;

import java.util.Date;

/**
 * 班子分项快照 poll_bz_item_snapshot（v3.1，只增不改）
 */
public class PollBzItemSnapshot
{
    private Long id;
    private Long taskId;
    private Long targetId;
    private Integer itemNo;
    private Integer aCnt;
    private Integer bCnt;
    private Integer cCnt;
    private Integer dCnt;
    private Integer eCnt;
    private Date createTime;

    public Long getId() { return id; }
    public void setId(Long id) { this.id = id; }
    public Long getTaskId() { return taskId; }
    public void setTaskId(Long taskId) { this.taskId = taskId; }
    public Long getTargetId() { return targetId; }
    public void setTargetId(Long targetId) { this.targetId = targetId; }
    public Integer getItemNo() { return itemNo; }
    public void setItemNo(Integer itemNo) { this.itemNo = itemNo; }
    public Integer getACnt() { return aCnt; }
    public void setACnt(Integer aCnt) { this.aCnt = aCnt; }
    public Integer getBCnt() { return bCnt; }
    public void setBCnt(Integer bCnt) { this.bCnt = bCnt; }
    public Integer getCCnt() { return cCnt; }
    public void setCCnt(Integer cCnt) { this.cCnt = cCnt; }
    public Integer getDCnt() { return dCnt; }
    public void setDCnt(Integer dCnt) { this.dCnt = dCnt; }
    public Integer getECnt() { return eCnt; }
    public void setECnt(Integer eCnt) { this.eCnt = eCnt; }
    public Date getCreateTime() { return createTime; }
    public void setCreateTime(Date createTime) { this.createTime = createTime; }
}
