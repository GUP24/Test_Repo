CREATE PROCEDURE stage.sp_get_TCS_FMLA_Flagsetting

AS

/******************************************************************
Purpose :	This Proc will get the customer needing the FMLA flags changed today in DB2

Inputs  :   			

Returns :   None

Authors :	Jay Buckley 	05/20/2021

History	:

Notes	:

EXEC sp_get_TCS_FMLA_Flagsetting

*******************************************************************/

DECLARE @intError			int
DECLARE @varMessage			varchar(2000)
DECLARE @varSPName			varchar(100)
DECLARE @varLogMsg			varchar(255)
Declare @dteRunDate			date
DECLARE @dtePriorRunDate	date

BEGIN TRY
/******************************************************************                                                                    
  Set Run Date                                                                    
*******************************************************************/                                                                     
	SET @varLogMsg = 'Set Run Date'

	SET @dteRunDate = CONVERT (VARCHAR(10),getdate(),101)

/******************************************************************                                                                    
  Set Prior Run Date                                                                    
*******************************************************************/

	SET @dtePriorRunDate = (Select Value from mapJobsRegistry
								Where mapJobsID = 7945
								And KeyValue = 'LastRunDT')

	If @dtePriorRunDate is NULL
	Begin
		SET @dtePriorRunDate = (Select TOP(1) ScheduledDate from mapJobsQueue
								Where mapJobsID = 7945
									And Status = 0
							order by mapJobsQueueID DESC)
	End

/******************************************************************
  Get Customers that need FMLA flag set or unset
*******************************************************************/
	SET @varLogMsg = 'Get Customers that need FMLA flag set or unset'

	SELECT CC.CustomerNumber, 'Y'
	FROM mapTCSCustomerConfig CC
	WHERE TCSActiveDate is not NULL
		AND TCSActiveDate < @dteRunDate
		AND FMLFlag = 1
		AND FMLEffectiveDate BETWEEN @dtePriorRunDate AND @dteRunDate

	UNION

	SELECT CC.CustomerNumber, 'N'
	FROM mapTCSCustomerConfig CC
	WHERE FMLTermDate BETWEEN @dtePriorRunDate AND @dteRunDate

/******************************************************************
  Update FMLAEffectiveDate for those FMLA customers not yet in DB2
*******************************************************************/
	SET @varLogMsg = 'Update FMLAEffectiveDate that need FMLA flag set but not in DB2'

	Update mapTCSCustomerConfig 
		Set FMLEffectiveDate = DATEADD(DAY, 1, @dteRunDate)
	WHERE (TCSActiveDate is NULL
			or TCSActiveDate !< @dteRunDate)
	AND FMLFlag = 1
	AND FMLEffectiveDate BETWEEN @dtePriorRunDate AND @dteRunDate

END TRY

BEGIN CATCH

   --Get the SP Name
   SELECT @varSPName = OBJECT_NAME(@@PROCID)

   -- Store the Error Message in the var
   SELECT @varMessage = 'Step:' + @varLogMsg + ';Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)

   --This will Raise the Error with the SP Name :: Error Message Set Above
   SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')

   RAISERROR(@varMessage, 16, 1)

END CATCH;

go
dba.stagetodbo
go