if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[mapGetLastDayOfCurrentMonth]') and xtype in (N'FN', N'IF', N'TF'))
drop function [dbo].[mapGetLastDayOfCurrentMonth]
GO

SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS OFF 
GO

CREATE FUNCTION [dbo].[mapGetLastDayOfCurrentMonth] (@dtToday 	datetime)  

/******************************************************************
Purpose :   This Proc will return the last day of the current month

Inputs  :   @dtToday	today date
		
Returns :   @dtLastDayDate	last day of the current month

Authors	:	Thuy Bui				??/??/????

History:	Thuy Bui				??/??/????

			Thuy Bui				12/02/2004	Corrected a bug. It will not work for December.

Notes:		
*******************************************************************/

RETURNS datetime

BEGIN 
	/*
	DECLARE @dtToday 		datetime

	SET 	@dtToday 		= GETDATE()
	*/
	
	DECLARE @dtLastDayDate 	datetime
	DECLARE @dtNextMonth	datetime
	DECLARE @vcMonth 		varchar(2)
	DECLARE @vcNMMonth 		varchar(2)
	DECLARE @vcLastDay 		varchar(2)
	DECLARE @vcYear			varchar(4)
	DECLARE @vcNMYear		varchar(4)
	

	SET @dtNextMonth 	= DATEADD(	
									M, 
									1, 
									@dtToday
									)

	SET @vcNMMonth 	= CAST( MONTH( @dtNextMonth ) AS VARCHAR )
	-- PRINT	@vcNMMonth
	
	SET @vcNMYear 	= CAST( YEAR( @dtNextMonth ) AS VARCHAR ) 
	-- PRINT	@vcNMYear

	SET @vcLastDay 		= CAST(
								DAY(
										DATEADD(
												D, 
												-1, 
												CAST(
														@vcNMMonth + 
														'/1/' + 
														@vcNMYear AS DATETIME
													)
												)
									)
										AS VARCHAR
								)
								
	-- PRINT	@vcLastDay

	SET @vcMonth 	= CAST( MONTH( @dtToday ) AS VARCHAR ) 
	SET @vcYear 	= CAST( YEAR( @dtToday ) AS VARCHAR ) 

	SET @dtLastDayDate = CAST( (@vcMonth + '/' + @vcLastDay + '/' + @vcYear) AS datetime )
	-- PRINT	@dtLastDayDate

	RETURN @dtLastDayDate
END



GO
SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

