package com.ruoyi.poll.domain.vo;

import com.ruoyi.common.annotation.Excel;

/**
 * 名册管理列表行（人员 + 两个完成情况）
 * <p>
 * 完成情况实时由 poll_bz_detail / poll_gb_detail 聚合，不落库：
 * 该任务下一条明细都没有 → 未完成；全部 status=1 → 已完成。
 *
 * @author ruoyi
 */
public class PollUserItem
{
    /** 届 id（查询条件，不展示） */
    private Long batchId;

    /** 主键 */
    private Long id;

    /** 工号 */
    @Excel(name = "工号")
    private String gh;

    /** 姓名 */
    @Excel(name = "姓名")
    private String xm;

    /** 所在单位 */
    @Excel(name = "所在单位")
    private String szdw;

    /** 当前身份: BEN/MID/LEADER */
    @Excel(name = "身份", readConverterExp = "BEN=本单位教职工,MID=中层干部,LEADER=校领导")
    private String currentIdentity;

    /** 状态: 0-正常, 1-停用 */
    @Excel(name = "状态", readConverterExp = "0=正常,1=停用")
    private String status;

    /** 班子任务应评条数 */
    private Integer bzTotal;

    /** 班子任务已交条数 */
    private Integer bzDone;

    /** 干部任务应评条数 */
    private Integer gbTotal;

    /** 干部任务已交条数 */
    private Integer gbDone;

    /** 班子测评完成情况：已完成 / 未完成 */
    @Excel(name = "班子测评完成情况")
    private String bzStatus;

    /** 干部测评完成情况：已完成 / 未完成 */
    @Excel(name = "干部测评完成情况")
    private String gbStatus;

    public Long getBatchId()
    {
        return batchId;
    }

    public void setBatchId(Long batchId)
    {
        this.batchId = batchId;
    }

    public Long getId()
    {
        return id;
    }

    public void setId(Long id)
    {
        this.id = id;
    }

    public String getGh()
    {
        return gh;
    }

    public void setGh(String gh)
    {
        this.gh = gh;
    }

    public String getXm()
    {
        return xm;
    }

    public void setXm(String xm)
    {
        this.xm = xm;
    }

    public String getSzdw()
    {
        return szdw;
    }

    public void setSzdw(String szdw)
    {
        this.szdw = szdw;
    }

    public String getCurrentIdentity()
    {
        return currentIdentity;
    }

    public void setCurrentIdentity(String currentIdentity)
    {
        this.currentIdentity = currentIdentity;
    }

    public String getStatus()
    {
        return status;
    }

    public void setStatus(String status)
    {
        this.status = status;
    }

    public Integer getBzTotal()
    {
        return bzTotal;
    }

    public void setBzTotal(Integer bzTotal)
    {
        this.bzTotal = bzTotal;
    }

    public Integer getBzDone()
    {
        return bzDone;
    }

    public void setBzDone(Integer bzDone)
    {
        this.bzDone = bzDone;
    }

    public Integer getGbTotal()
    {
        return gbTotal;
    }

    public void setGbTotal(Integer gbTotal)
    {
        this.gbTotal = gbTotal;
    }

    public Integer getGbDone()
    {
        return gbDone;
    }

    public void setGbDone(Integer gbDone)
    {
        this.gbDone = gbDone;
    }

    public String getBzStatus()
    {
        return bzStatus;
    }

    public void setBzStatus(String bzStatus)
    {
        this.bzStatus = bzStatus;
    }

    public String getGbStatus()
    {
        return gbStatus;
    }

    public void setGbStatus(String gbStatus)
    {
        this.gbStatus = gbStatus;
    }
}
