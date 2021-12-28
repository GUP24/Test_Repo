/****** Object:  User Defined Function dbo.mapMax3Date    Script Date: 2003-06-12 5:00:52 PM ******/
if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[mapMax3Date]') and xtype in (N'FN', N'IF', N'TF'))
drop function [dbo].[mapMax3Date]
GO

SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS OFF 
GO

/****** Object:  User Defined Function dbo.mapMax3Date    Script Date: 2003-06-12 5:00:52 PM ******/
CREATE FUNCTION [dbo].[mapMax3Date] (@dtDate1 datetime, @dtDate2 datetime, @dtDate3 datetime)  

RETURNS datetime

BEGIN 
	DECLARE @dtMaxDate datetime

	SET @dtMaxDate = [dbo].[mapMaxDate](@dtDate3, [dbo].[mapMaxDate](@dtDate1, @dtDate2))
	
	RETURN @dtMaxDate
END



GO

SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

