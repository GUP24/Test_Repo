Create Procedure stage.sp_get_Fineos_Payment_Parameters (
	@intJobID int,
	@intClientID int,
	@TDWhereClause varchar(max) = NULL output)

As Begin

/******************************************************************
Purpose : This Proc will get the parameters for Fineos Claim Payments feeds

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
		  Set Run Date
		*******************************************************************/	
		Set @varLogMsg = 'Set Run Date'	

		Exec sp_mapGetDBRegValue @intClientID, 
								@intJobID, 
								'JobRunDate',
								@vcRegValue OUTPUT
									
		If (@vcRegValue Is Null or IsDate(@vcRegValue) = 0)
		Begin
			Set @drunDate = GetDate()
		End
		Else
		Begin
			Set @drunDate = Convert (DateTime, @vcRegValue)
		End

--		Set @dtPayStart = DateAdd (dd,-1,DateAdd (Week, DateDiff (Week, 0, @dRunDate),0))              
--		Set @dtPayEnd = @dRunDate
		Set @dtPayEnd = DateAdd (dd,-1,DateAdd (Week, DateDiff (Week, 0, @dRunDate),-1))              
		Set @dtPayStart = DateAdd (dd,-6,@dtPayEnd)

		Set @vcRegValue = NULL

		Set @varLogMsg = @varLogMsg + ' - ' + Convert (Varchar,@dRunDate,23) + ' Period ' + Convert (Varchar,@dtPayStart,23) + ' - ' + Convert (Varchar,@dtPayEnd,23)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Build Where Clause
		*******************************************************************/
		Set @varLogMsg = 'Build Where Clause'
/*
		Set @TDWhereClause = 'Where d1.name IN (''Active'') '
							+ ' And tcs.referencenumb IN (''599955'')'
							+ ' And (tfixopt.i IS NOT NULL OR pei.paymenttype = ''Adhoc'')'
							+ ' And pei.PaymentTrigge (Date) (Format ''YYYY-MM-DD'') >= ''' + Convert (Varchar, @dtPayStart,23) + ''''
							+ ' And pei.PaymentTrigge (Date) (Format ''YYYY-MM-DD'') <= ''' + Convert (Varchar, @dtPayEnd,23) + ''''
							+ '	And d1.NAME IN (''STD ASO'')'
--							+ ' And tpoe.PeriodStartDa (Date) (Format ''YYYY-MM-DD'') >= ''' + Convert (Varchar, @dtPayStart,23) + ''''
--							+ ' And tpoe.PeriodEndDate (Date) (Format ''YYYY-MM-DD'') <= ''' + Convert (Varchar, @dtPayEnd,23) + ''''
--							+ ' And tpoe.PeriodStartDa (Date) (Format ''YYYY-MM-DD'') <= ''' + Convert (Varchar,@dRunDate,23) + ''''
--							+ ' And tpoe.PeriodEndDate (Date) (Format ''YYYY-MM-DD'') >= ''' + Convert (Varchar,@dRunDate,23) + ''''
--+ ' And pei.PaymentTrigge (Date) (Format ''YYYY-MM-DD'') = ''2019-12-04'''
--+ ' And pei.PaymentTrigge (Date) (Format ''YYYY-MM-DD'') = ''2019-12-06'''
							+ ' And tcs.ReferenceNumb In ('
*/
		Set @TDWhereClause = 'Where pei.status IN (''Active'') '
							+ '	And pei.contractref like ''599955%'' ' 
							+ ' And (tfixopt.i IS NOT NULL OR pei.paymenttype = ''Adhoc'')'
							+ ' And PEI.CHECKCUTTING NOT IN (''Check Cutting'', ''Unknown'')'
							+ ' And pei.PaymentTrigge (Date) (Format ''YYYY-MM-DD'') >= ''' + Convert (Varchar, @dtPayStart,23) + ''''
							+ ' And pei.PaymentTrigge (Date) (Format ''YYYY-MM-DD'') <= ''' + Convert (Varchar, @dtPayEnd,23) + ''''
							+ ' And tcs.ReferenceNumb In ('





		Select @TDWhereClause = ISNULL(@TDWhereClause + ',','') + '''' + basPolicyId + ''''
		From mapJobBASPolicy
		Where mapJobID = @intJobID

		Set @TDWhereClause = Replace (@TDWhereClause,'(,','(') + ')'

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


