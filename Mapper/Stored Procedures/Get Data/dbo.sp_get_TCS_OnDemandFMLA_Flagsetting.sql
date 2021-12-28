CREATE PROCEDURE stage.sp_get_TCS_OnDemandFMLA_Flagsetting

AS

/******************************************************************
Purpose :	This Proc will get the customers needing on demand term date and FMLA flags changed
			in DB2. The job that will use the SSIS package to get these records will be run throughout
			the day. Current plan is hourly.

Inputs  :   			

Returns :   None

Authors :	Jay Buckley 	08/26/2021

History	:

Notes	:

EXEC sp_get_TCS_OnDemandFMLA_Flagsetting

*******************************************************************/

DECLARE @intError			int
DECLARE @varMessage			varchar(2000)
DECLARE @varSPName			varchar(100)
DECLARE @varLogMsg			varchar(255)
Declare @dteRunDate			date

BEGIN TRY
/******************************************************************                                                                    
  Set Run Date                                                                    
*******************************************************************/                                                                     
	SET @varLogMsg = 'Set Run Date'

	SET @dteRunDate = CONVERT (VARCHAR(10),getdate(),101)

/******************************************************************
  Create a temp table with the latest 'U' rows from mapTCSCustoemrConfig
  with a DataChangeDate of today.
*******************************************************************/
	SET @varLogMsg = 'Load Latest U rows from today into #Tmp_History'

	Select A.*
		Into #Tmp_History
	From mapTCSCustomerConfigHistory A
		Inner Join (Select B.CustomerNumber, max(B.DataChangeDate) as MaxDate
			         From mapTCSCustomerConfigHistory B
                     Group by B.CustomerNumber) B
			On (A.CustomerNumber = B.CustomerNumber
                           --- B.ActionFlag = 'U'
				And A.DataChangeDate = MaxDate)
	Where CONVERT(date, A.DataChangeDate) = @dteRunDate
                     And A.ActionFlag = 'U'

/******************************************************************
  Get the records for updating the term date and FMLA Flags
 *******************************************************************/
	SET @varLogMsg = 'Get the records for updating the term date and FMLA Flags'

	SELECT T.CustomerNumber, ISNULL(CONVERT(VARCHAR(10),T.TCSEffectiveDate,21),'9999-99-99'), 
				ISNULL(CONVERT(VARCHAR(10),T.TCSTermDate,21),'9999-99-99'),
				' ', 'UPDATEDates'
	FROM #Tmp_History T
	WHERE CONVERT(date, T.TCSActiveDate) is not NULL
		AND CONVERT(date, T.TCSActiveDate) < @dteRunDate

	UNION
	
	SELECT T.CustomerNumber, '9999-99-99', '9999-99-99', 'Y', 'UPDATEFLAG'
	FROM #Tmp_History T
	WHERE CONVERT(date, T.TCSActiveDate) is not NULL
		AND CONVERT(date, T.TCSActiveDate) < @dteRunDate
		AND T.FMLFlag = 1
		AND CONVERT(date, T.FMLEffectiveDate) <= @dteRunDate
		AND CONVERT(date, T.FMLTermDate) is NULL

	UNION

	SELECT T.CustomerNumber, '9999-99-99', '9999-99-99', 'N', 'UPDATEFLAG'
	FROM #Tmp_History T
	WHERE CONVERT(date, T.TCSActiveDate) is not NULL
		AND CONVERT(date, T.TCSActiveDate) < @dteRunDate
		AND (T.FMLFlag = 0
				or CONVERT(date, T.FMLTermDate) <= @dteRunDate)

/******************************************************************
  Update FMLAEffectiveDate for those FMLA customers not yet in DB2
*******************************************************************/
	SET @varLogMsg = 'Update FMLAEffectiveDate that need FMLA flag set but not in DB2'

	Update mapTCSCustomerConfig 
		Set FMLEffectiveDate = DATEADD(DAY, 1, @dteRunDate)
	WHERE (TCSActiveDate is NULL
			or TCSActiveDate !< @dteRunDate)
	AND FMLFlag = 1
	AND FMLEffectiveDate <= @dteRunDate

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