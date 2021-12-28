create Procedure stage.sp_BATL_JobLogic_HarlandClarke_Payroll (
	@intClientID as int,
	@intJobID as int,
	@intSystemID as int,
	@intJobRunLogID as int,
	@intTestMode as int,
	@intAuditMode as int,
	@intTrackChanges as int)

As Begin

	/******************************************************************
	Purpose : This Proc will run logic for Harland Clarke P01 and P02 Payroll files
			  to exclude records effective more than 10 days after the run date.

	Inputs : ClientID
	JobID
	TestMode
	AuditMode
	TrackChanges

	Returns : None

	Authors : Sean Macklin	14-Nov-2014	QC#195045
	
	History : QC #202036 - Added Job Run date support
				QC #203960 - LSH - Harland Clarke - P01 (2940) and P02 (2964) files - SR972952

	Notes : 

	Declare @intClientID int
	Declare @intJobID int
	Declare @intJobRunLogID int
	Declare @intTestMode int
	Declare @intAuditMode int
	Declare @intTrackChanges int
	Declare @intSystemID int

	Set @intClientID = 22059
	Set @intJobID = 3335
	Set @intJobRunLogID = -1
	Set @intTestMode = 1
	Set @intAuditMode = 0
	Set @intTrackChanges = 0
	Set @intSystemID = 3

	exec sp_BATL_JobLogic_HarlandClarke_Payroll @intClientID,
														@intJobID,
														@intSystemID,
														@intJobRunLogID,
														@intTestMode,
														@intAuditMode,
														@intTrackChanges

	*******************************************************************/

	Declare @intError int
	Declare @varMessage varchar(255)
	Declare @varSPName varchar(50)

	Declare @varStoredProc varchar(200)
	Declare @varLogMsg varchar(500)
	Declare @vcRegValue varchar(255)
	Declare @intPayFrequency int
	Declare @dtPayStart datetime
	Declare @dtPayEnd datetime
	Declare @runDate datetime
	Declare @historicFile bit

	Set @varStoredProc = 'sp_BATL_JobLogic_HarlandClarke_Payroll'
	
--QC 202036
DECLARE @dtRunDate  datetime  
DECLARE @dtePayrollBeginDate  DATETIME  -- return value not used                                                        
DECLARE @dtePayrollEndDate    DATETIME  -- return value not used 
DECLARE @intDaysInJobPeriod as int = 1  -- set to 1 since return values above not used
declare @CoverageChangeMinIntervalInDaysString varchar(255)
declare @CoverageChangeMinIntervalInDays int
declare @CoverageChangeMaxIntervalInDaysString varchar(255)
declare @CoverageChangeMaxIntervalInDays int


/******************************************************************  
   Get Run Date  
*******************************************************************/  
SET @varLogMsg = 'Get Run Date'  
  
 
EXEC sp_Util_BAS_PayPeriodDates @intClientID,
                                @intJobID,
                                @intDaysInJobPeriod,  --# of days in period
                                0,  -- do not update LastRunDate
                                @dtRunDate OUTPUT,
                                @dtePayrollBeginDate OUTPUT, 
                                @dtePayrollEndDate OUTPUT
                                
  
 SELECT @varLogMsg = @varLogMsg + ' - ' + CONVERT(VARCHAR, @dtRunDate, 101)  
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg  
-- QC 20236 END BLOCK

	Begin Try


-- QC 203960 BEGIN BLOCK
	/******************************************************************
	Get the CoverageChangeMinIntervalInDays registry value
	*******************************************************************/


	EXEC	sp_mapGetDBRegValue @intClientID, 
								@intJobID, 
								'CoverageChangeMinIntervalInDays',
								@CoverageChangeMinIntervalInDaysString OUTPUT

	select @CoverageChangeMinIntervalInDays = CONVERT(int,@CoverageChangeMinIntervalInDaysString)

	set @varLogMsg = 'CoverageChangeMinIntervalInDays is ' + @CoverageChangeMinIntervalInDaysString
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg



	/******************************************************************
	Get the CoverageChangeMaxIntervalInDays registry value
	*******************************************************************/


	EXEC	sp_mapGetDBRegValue @intClientID, 
								@intJobID, 
								'CoverageChangeMaxIntervalInDays',
								@CoverageChangeMaxIntervalInDaysString OUTPUT

	select @CoverageChangeMaxIntervalInDays = CONVERT(int,@CoverageChangeMaxIntervalInDaysString)

	set @varLogMsg = 'CoverageChangeMaxIntervalInDays is ' + @CoverageChangeMaxIntervalInDaysString
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg


		/******************************************************************
		Exclude Future Effective Dates
		*******************************************************************/

		Set @varLogMsg = 'Exclude Future Effective Dates'

		Update DI
			Set DI.mapErrorCode = 99
		From DataIOGenericBSWIFT DI  
		Where	DI.mapJobID = @intJobID  
		--	QC #202036
			And IsNull (Cast (Field7 As Date),'9999/01/01') >= DateAdd(Day,@CoverageChangeMaxIntervalInDays,@dtRunDate)
		--	And IsNull (Cast (Field7 As Date),'9999/01/01') >= DateAdd(Day,10,GetDate())

		Set @varLogMsg = @varLogMsg + Cast (@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg




	Set @varLogMsg = 'Update Effective Date field.'

	UPDATE DI  
	SET DI.Field7 = CONVERT(VARCHAR(20),case
						when IsNull (Cast (Field7 As Date),'9999/01/01') <= @dtRunDate
								then DateAdd(Day,@CoverageChangeMinIntervalInDays,@dtRunDate)
						when IsNull (Cast (Field7 As Date),'9999/01/01') > @dtRunDate 
							and IsNull (Cast (Field7 As Date),'9999/01/01') <= DateAdd(Day,@CoverageChangeMaxIntervalInDays,@dtRunDate)
								then IsNull (Cast (Field7 As Date),'9999/01/01')
					end,101)
	FROM DataIOGenericBSWIFT DI 
	WHERE DI.mapJobID = @intJobID  

	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg




	End Try

	Begin Catch

		--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



		-- Store the Error Message in the var
		Select @varMessage =
		Case @intError
			When 1 Then 'Error: There was a problem with ' + @varLogMsg + '.'
			Else 'General Error at ' + Cast(@intError as varchar)
		End

		--This will Raise the Error with the SP Name :: Error Message Set Above
		Set @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')

		/*************************************************************************
		Log Error and Conclude Job Logging to mapDataProcessorMonitor
		*************************************************************************/
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0, 0

		RaisError (@varMessage, 16, 1)

	End Catch

End

go
dba.stagetodbo
go
