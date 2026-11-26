package com.ruoyi.poll.constant;

import java.math.BigDecimal;

/**
 * 测评业务枚举
 * <p>
 * 把对象类型、身份、等次收敛成枚举，避免 Service 里散落魔法字符串。
 * 数据库存的是 code（1/2、BEN/MID/LEADER、A~E），枚举负责 code 与页面路径互转。
 *
 * @author ruoyi
 */
public final class PollEnums
{
    private PollEnums()
    {
    }

    /**
     * 测评对象类型：班子 / 干部
     * <p>
     * code 与数据库 target_type 一致；path 用于 /poll/target/{bz|gb} 路由。
     */
    public enum TargetType
    {
        BZ(1, "bz", "班子"),
        GB(2, "gb", "干部");

        private final int code;
        private final String path;
        private final String label;

        TargetType(int code, String path, String label)
        {
            this.code = code;
            this.path = path;
            this.label = label;
        }

        public int getCode()
        {
            return code;
        }

        public String getPath()
        {
            return path;
        }

        public String getLabel()
        {
            return label;
        }

        /** 按数据库 target_type 取枚举，非法值返回 null */
        public static TargetType fromCode(Integer code)
        {
            if (code == null)
            {
                return null;
            }
            for (TargetType t : values())
            {
                if (t.code == code)
                {
                    return t;
                }
            }
            return null;
        }

        /** 按 URL 路径 bz/gb 取枚举，非法值返回 null */
        public static TargetType fromPath(String path)
        {
            if (path == null)
            {
                return null;
            }
            for (TargetType t : values())
            {
                if (t.path.equalsIgnoreCase(path.trim()))
                {
                    return t;
                }
            }
            return null;
        }
    }

    /**
     * 评议人身份：本单位教职工 / 中层干部 / 校领导
     */
    public enum Identity
    {
        BEN("本单位教职工"),
        MID("中层干部"),
        LEADER("校领导");

        private final String label;

        Identity(String label)
        {
            this.label = label;
        }

        public String getCode()
        {
            return name();
        }

        public String getLabel()
        {
            return label;
        }

        /** 按库里的 BEN/MID/LEADER 取枚举，非法值返回 null */
        public static Identity fromCode(String code)
        {
            if (code == null)
            {
                return null;
            }
            for (Identity i : values())
            {
                if (i.name().equalsIgnoreCase(code.trim()))
                {
                    return i;
                }
            }
            return null;
        }
    }

    /**
     * 评价等次：好 / 较好 / 一般 / 较差 / 差
     * <p>
     * name() 就是库里的 A~E；折算分仍以 {@link PollConstants#scoreMap()} 为准，避免两处口径。
     */
    public enum Level
    {
        A("好"),
        B("较好"),
        C("一般"),
        D("较差"),
        E("差");

        private final String label;

        Level(String label)
        {
            this.label = label;
        }

        public String getCode()
        {
            return name();
        }

        public String getLabel()
        {
            return label;
        }

        public BigDecimal getScore()
        {
            return PollConstants.scoreMap().get(name());
        }

        /** 按 A~E 取枚举，非法值返回 null */
        public static Level fromCode(String code)
        {
            if (code == null)
            {
                return null;
            }
            for (Level l : values())
            {
                if (l.name().equalsIgnoreCase(code.trim()))
                {
                    return l;
                }
            }
            return null;
        }
    }
}
