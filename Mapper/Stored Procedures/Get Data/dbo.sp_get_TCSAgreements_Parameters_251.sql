Create Procedure stage.sp_get_TCSAgreements_Parameters_251 (
	@intJobID int,
	@intClientID int,
	@TDWhereClause varchar(max) = NULL output)

As Begin

/******************************************************************
Purpose : This Proc will get the parameters for TCS Agreements validation table

Inputs :

Returns : None

Authors : Sean Macklin 31-Oct-2019

History:

Notes:

Declare @intJobID int
Declare @intClientID int

Exec sp_get_VB_Billing_ParametersV3 @intJobID, @intClientID

*******************************************************************/

	Declare @intError int
	Declare @varMessage varchar(2000)
	Declare @varSPName varchar(100)
	Declare @varLogMsg varchar(255)

	Declare @intJobRunLogID int
	Declare @vcRegValue varchar(255)
	Declare @dRunDate	DateTime
	Declare @dtPayStart Date
	Declare @dtPayEnd  Date

	Set @varSPName = object_name(@@procid)

	Begin Try

		/******************************************************************
		Get JobRunLogID
		*******************************************************************/
		Set @varLogMsg = 'Get JobRunLogID'

		Exec sp_mapGetDBRegValue @intClientID,
								@intJobID,
								'CurrentJobRunLogID',
								@vcRegValue OUTPUT

		Set @intJobRunLogID = @vcRegValue

		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Build Where Clause
		*******************************************************************/
		Set @varLogMsg = 'Build Where Clause'

		Set @TDWhereClause = ' And T91.I_POL In ('''''

		Select @TDWhereClause = ISNULL(@TDWhereClause + ',','') + '''' + Policy + ''''
		From (Select Distinct
					LTRim (RTRim(Policy)) As Policy
				From DataIOtcsValidationCoverage_251
				Where	mapJobID = @intJobID
					And IsNull (Policy,'') <> '') D

		Set @TDWhereClause = @TDWhereClause  + ')'

		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @TDWhereClause

	End Try

	Begin Catch
	   Select @varSPName = OBJECT_NAME(@@PROCID)

	   -- Store the Error Message in the var
	   Select @varMessage = ERROR_MESSAGE()

	   --This will Raise the Error with the SP Name :: Error Message Set Above
	   Set @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')

	   /*************************************************************************
		Log Error and Conclude Job Logging to mapDataProcessorMonitor
		*************************************************************************/
	   Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0

	   RaisError (@varMessage, 16, 1)
	End Catch

End
Go

Exec dba.StageToDBO
Go