CREATE PROCEDURE stage.sp_get_Date_Period_Length_And_Offset_From_Dates
(
	@RunDate datetime,	
	@BeginDate datetime,
	@EndDate datetime
)  
  
AS  
  
/******************************************************************  
Purpose :	This Proc will return the PeriodLength and PeriodEndOffset
			based on the dates passed in (the calculations used are
			based on the calculations used in sp_get_ASO_Report_Parameters)

Inputs  :   			  
    
Returns :   PeriodEndOffset int
			PeriodLength	int
  
Authors :	Jeremy Gannaway		03/16/2012
  
History:    
 
Notes:  

DECLARE @RunDate	datetime
DECLARE @BeginDate	datetime
DECLARE @EndDate	datetime

EXEC sp_get_Date_Period_Length_And_Offset_From_Dates @RunDate, @BeginDate, @EndDate
  
*******************************************************************/  
  
SELECT	DATEDIFF(dd, @RunDate, @EndDate)			as PeriodEndOffset,
		(DATEDIFF(dd, @EndDate, @BeginDate)/-1) + 1	as PeriodLength

RETURN  
  
GO

EXEC	dba.StageToDBO

GO