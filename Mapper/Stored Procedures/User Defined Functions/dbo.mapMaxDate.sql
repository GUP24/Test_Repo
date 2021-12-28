if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[mapMaxDate]') and xtype in (N'FN', N'IF', N'TF'))
drop function [dbo].[mapMaxDate]
GO

SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS OFF 
GO

CREATE FUNCTION [dbo].[mapMaxDate] (@dtDate1 datetime, @dtDate2 datetime)  

RETURNS datetime

BEGIN 
	DECLARE @dtMaxDate datetime

	SELECT @dtMaxDate = 
		CASE 
			WHEN @dtDate1 IS NULL	 AND @dtDate2 IS NOT NULL 	THEN @dtDate2
			WHEN @dtDate1 IS NOT NULL 	AND @dtDate2 IS NULL 	THEN @dtDate1
			WHEN @dtDate1 IS NOT NULL 	AND @dtDate2 IS NOT NULL 	THEN 
				CASE
					WHEN @dtDate1 > @dtDate2 THEN
						@dtDate1
					ELSE @dtDate2
				END
			ELSE Null
		END

	RETURN @dtMaxDate
END



GO
SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

