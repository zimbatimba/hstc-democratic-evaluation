package com.ruoyi.poll.constant;

import java.math.BigDecimal;
import java.util.ArrayList;
import java.util.Collections;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import com.ruoyi.poll.constant.PollEnums.TargetType;
import com.ruoyi.poll.domain.vo.PollItem;

/**
 * 测评业务常量
 * <p>
 * 把「身份码、对象类型、等次折算分、评价项清单」集中在一处，
 * Service 和前端都不再散落魔法字符串。
 *
 * @author ruoyi
 */
public class PollConstants
{
    private PollConstants()
    {
    }

    /** 身份：本单位教职工 */
    public static final String IDENTITY_BEN = "BEN";

    /** 身份：中层干部 */
    public static final String IDENTITY_MID = "MID";

    /** 身份：校领导 */
    public static final String IDENTITY_LEADER = "LEADER";

    /** 任务状态：进行中 */
    public static final long TASK_RUNNING = 0L;

    /** 任务状态：已结束 */
    public static final long TASK_FINISHED = 1L;

    /** 届次状态：进行中 */
    public static final long BATCH_RUNNING = 0L;

    /** 届次状态：已结束 */
    public static final long BATCH_FINISHED = 1L;

    /** 明细状态：未交 */
    public static final long DETAIL_UNSUBMITTED = 0L;

    /** 明细状态：已交 */
    public static final long DETAIL_SUBMITTED = 1L;

    /** 等次 → 折算分：好 1.0 / 较好 0.8 / 一般 0.6 / 较差 0.4 / 差 0.2 */
    private static final Map<String, BigDecimal> SCORE_MAP;

    static
    {
        Map<String, BigDecimal> map = new LinkedHashMap<>();
        map.put("A", new BigDecimal("1.0"));
        map.put("B", new BigDecimal("0.8"));
        map.put("C", new BigDecimal("0.6"));
        map.put("D", new BigDecimal("0.4"));
        map.put("E", new BigDecimal("0.2"));
        SCORE_MAP = Collections.unmodifiableMap(map);
    }

    /** 等次文案，前端单选项直接用 */
    private static final Map<String, String> LEVEL_NAME;

    static
    {
        Map<String, String> map = new LinkedHashMap<>();
        map.put("A", "好");
        map.put("B", "较好");
        map.put("C", "一般");
        map.put("D", "较差");
        map.put("E", "差");
        LEVEL_NAME = Collections.unmodifiableMap(map);
    }

    /**
     * 等次折算分，非法等次按 0 处理
     */
    public static BigDecimal scoreOf(String level)
    {
        BigDecimal score = SCORE_MAP.get(level);
        return score == null ? BigDecimal.ZERO : score;
    }

    public static Map<String, BigDecimal> scoreMap()
    {
        return SCORE_MAP;
    }

    public static Map<String, String> levelMap()
    {
        return LEVEL_NAME;
    }

    /**
     * 评议人类型文案（列表页「评议人类型」列），与老系统一致
     */
    public static String identityName(String identityType)
    {
        if (IDENTITY_LEADER.equals(identityType))
        {
            return "学校领导评价";
        }
        if (IDENTITY_MID.equals(identityType))
        {
            return "中层干部评价";
        }
        return "本单位评价";
    }

    /** 按数据库 target_type（1/2）取评价项 */
    public static List<PollItem> itemsOf(long targetType)
    {
        return itemsOf(TargetType.fromCode((int) targetType));
    }

    /**
     * 某类对象的评价项清单（不含「总体评价」）
     * 班子 10 项、干部 5 项，与老系统两张测评表逐条对齐。
     */
    public static List<PollItem> itemsOf(TargetType targetType)
    {
        List<PollItem> items = new ArrayList<>();
        if (TargetType.BZ == targetType)
        {
            items.add(new PollItem("item1", "坚持党的全面领导，坚决落实“两个维护”"));
            items.add(new PollItem("item2", "贯彻中央、省委和学校党委决策部署"));
            items.add(new PollItem("item3", "贯彻“五聚焦”发展战略"));
            items.add(new PollItem("item4", "领导能力和专业化建设"));
            items.add(new PollItem("item5", "工作实绩"));
            items.add(new PollItem("item6", "执行民主集中制，团结协作"));
            items.add(new PollItem("item7", "依法依规办事"));
            items.add(new PollItem("item8", "人才师资队伍建设"));
            items.add(new PollItem("item9", "履行全面从严治党主体责任"));
            items.add(new PollItem("item10", "加强基层组织建设"));
        }
        else
        {
            items.add(new PollItem("item1", "政治品质、道德品行"));
            items.add(new PollItem("item2", "专业素养、工作能力"));
            items.add(new PollItem("item3", "履职尽责、工作实绩"));
            items.add(new PollItem("item4", "担当精神、工作作风"));
            items.add(new PollItem("item5", "遵规守矩、党风廉政"));
        }
        return items;
    }
}