/****** Object:  User Defined Function dbo.mapGetFirstOfTheMonthFollowingDate    Script Date: 1/4/2005 11:33:15 AM ******/
if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[mapGetFirstOfTheMonthFollowingDate]') and xtype in (N'FN', N'IF', N'TF'))
drop function [dbo].[mapGetFirstOfTheMonthFollowingDate]
GO

SET QUOTED_IDENTIFIER ON 
GO
SET ANSI_NULLS ON 
GO

/****** Object:  User Defined Function dbo.mapGetFirstOfTheMonthFollowingDate    Script Date: 1/4/2005 11:33:15 AM ******/

CREATE  FUNCTION [dbo].[mapGetFirstOfTheMonthFollowingDate] (@dtToday  datetime)    
  
RETURNS datetime  
  
BEGIN   

Declare @dtTmp as datetime
Declare @effdate as datetime
/*
DECLARE @dtToday as datetime
Set @dtToday = getdate()
*/
Set @dtTmp = dateAdd(m, 1, @dtToday)

set @effdate =  convert(varchar, 
				(
					cast(month(@dtTmp) as varchar) + 
					'/1/' + 
					cast(year(@dtTmp) as varchar)
				), 
				112
			)

 RETURN @effdate  
END  
  
  
  



GO

SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

