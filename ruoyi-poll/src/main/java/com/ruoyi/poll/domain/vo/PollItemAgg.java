package com.ruoyi.poll.domain.vo;

/**
 * 分项得票聚合（归档快照的统一读写结构）
 * <p>
 * 班子 10 项、干部 5 项，差异只体现在 itemNo 的取值范围，结构本身一致。
 */
public class PollItemAgg
{
    private Long targetId;

    /** 1..N */
    private Integer itemNo;

    private Integer aCnt;

    private Integer bCnt;

    private Integer cCnt;

    private Integer dCnt;

    private Integer eCnt;

    public PollItemAgg()
    {
    }

    public PollItemAgg(Long targetId, Integer itemNo)
    {
        this.targetId = targetId;
        this.itemNo = itemNo;
        this.aCnt = 0;
        this.bCnt = 0;
        this.cCnt = 0;
        this.dCnt = 0;
        this.eCnt = 0;
    }

    /** 按等次下标 0~4（A~E）累加 */
    public void add(int levelIndex)
    {
        switch (levelIndex)
        {
            case 0:
                aCnt = aCnt + 1;
                break;
            case 1:
                bCnt = bCnt + 1;
                break;
            case 2:
                cCnt = cCnt + 1;
                break;
            case 3:
                dCnt = dCnt + 1;
                break;
            case 4:
                eCnt = eCnt + 1;
                break;
            default:
                break;
        }
    }

    public Long getTargetId()
    {
        return targetId;
    }

    public void setTargetId(Long targetId)
    {
        this.targetId = targetId;
    }

    public Integer getItemNo()
    {
        return itemNo;
    }

    public void setItemNo(Integer itemNo)
    {
        this.itemNo = itemNo;
    }

    public Integer getACnt()
    {
        return aCnt;
    }

    public void setACnt(Integer aCnt)
    {
        this.aCnt = aCnt;
    }

    public Integer getBCnt()
    {
        return bCnt;
    }

    public void setBCnt(Integer bCnt)
    {
        this.bCnt = bCnt;
    }

    public Integer getCCnt()
    {
        return cCnt;
    }

    public void setCCnt(Integer cCnt)
    {
        this.cCnt = cCnt;
    }

    public Integer getDCnt()
    {
        return dCnt;
    }

    public void setDCnt(Integer dCnt)
    {
        this.dCnt = dCnt;
    }

    public Integer getECnt()
    {
        return eCnt;
    }

    public void setECnt(Integer eCnt)
    {
        this.eCnt = eCnt;
    }
}