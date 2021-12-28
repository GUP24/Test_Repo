Create Procedure stage.sp_JobLogic_PayDed_AA_Draw_File (
	@intClientID as int,
	@intJobID as int,
	@intSystemID as int,
	@intLogLoadID as int,
	@intTestMode as int,
	@intAuditMode as int,
	@intTrackChanges as int)

As Begin

/******************************************************************
Purpose : This proc will map extracted data for PayDed Type AA files

Inputs : ClientID
JobID
LoadLogID
TestMode
AuditMode
TrackChanges

Returns : None

Authors : Sean Macklin 03-Nov-2017

History :

Notes :

*******************************************************************/

	Declare @intError int
	Declare @varMessage varchar(255)
	Declare @varSPName varchar(50)

	Declare @varLogMsg varchar(200)


	Set NoCount On
	Select @varSPName = OBJECT_NAME(@@PROCID)

	Begin Try


		/*******************************************************************************************
		Update PayrollDeliveryLayout
		*******************************************************************************************/
		Set @varLogMsg = 'Update PayrollDeliveryLayout'

		Update DataIOPayDedHeader
			Set PayrollDeliveryLayout = 'AA'
		Where mapJobID = @intJobID


		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varSPName, @varLogMsg

		/*******************************************************************************************
		Update EmployeeDrawAmount to calculate semi-monthly amounts
		*******************************************************************************************/
		Set @varLogMsg = 'Update EmployeeDrawAmount (Calculate Semi-Monthly Amounts)'

		Update DataIOPayDedDetailAA
			Set PayrollEmployeeDrawAmount = Cast (PayrollEmployeeDrawAmount AS int) / 2
		Where mapJobID = @intJobID

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varSPName, @varLogMsg

		/*******************************************************************************************
		Update EmployeeDrawAmount to combine EE & SP amounts
		*******************************************************************************************/
		Set @varLogMsg = 'Update EmployeeDrawAmount (Combine EE & SP)'

		Update EE
			Set EE.PayrollEmployeeDrawAmount = Cast (EE.PayrollEmployeeDrawAmount As int) + Cast (SP.PayrollEmployeeDrawAmount As int)
		From DataIOPayDedDetailAA EE
		Inner Join DataIOPayDedDetailAA SP
			On	EE.mapJobID = SP.mapJobID
			And	EE.PayrollEmployeeID = SP.PayrollEmployeeID
			And	EE.Filler1 = '1'
			And	SP.Filler1 = '2'
		Where EE.mapJobID = @intJobID

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varSPName, @varLogMsg

	End Try

	Begin Catch
		Select @varSPName = OBJECT_NAME(@@PROCID)

		Select @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER() as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE() as varchar)

		Set @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')

		/*************************************************************************
		Log Error and Conclude Job Logging to mapDataProcessorMonitor
		*************************************************************************/
		Exec sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, 'Error', @varMessage, 0,0
		RaisError(@varMessage, 16, 1)

	End Catch

End
Go

Exec dba.StageToDbo
Go