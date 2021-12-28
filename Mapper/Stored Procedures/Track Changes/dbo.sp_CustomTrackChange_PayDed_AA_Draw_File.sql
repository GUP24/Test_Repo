CREATE PROCEDURE stage.sp_CustomTrackChange_PayDed_AA_Draw_File (
	@intClientID as int,
	@intJobID as int,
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
	Declare @varSPName varchar(200)
	Declare @varLogMsg varchar(200)

	Set NoCount On

	Begin Try
		Set @varSPName = OBJECT_NAME(@@PROCID)

		/*******************************************************************************************
		Update PayrollRecordType to reflect mapActionCode
		*******************************************************************************************/
		Set @varLogMsg = 'Update PayrollRecordType to Reflect mapActionCode'

		Update DataIOPayDedDetailAA
			Set PayrollRecordType = mapActionCode
		Where mapJobID = @intJobID

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varSPName, @varLogMsg

		/*******************************************************************************************
		Update EmployeeDrawAmount to zero draw amount for terms
		*******************************************************************************************/
		Set @varLogMsg = 'Update EmployeeDrawAmount (Zero for Terms)'

		Update DataIOPayDedDetailAA
			Set PayrollEmployeeDrawAmount = 0
		Where	mapJobID = @intJobID
			And PayrollRecordType = 'T'

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varSPName, @varLogMsg

		/*******************************************************************************************
		Send Terms Once
		*******************************************************************************************/
		Set @varLogMsg = 'Error #99 - Send Terms Once'

		Update DO
		Set mapErrorCode = '99'
		From DataIOPayDedDetailAA DO
		Inner Join ArchiveDataIOPayDedDetailAA ADO
			On	DO.mapJobID = ADO.mapJobID
			And DO.PayrollEmployeeID = ADO.PayrollEmployeeID
			And DO.Filler1 = ADO.Filler1
			And DO.mapDirectionFlag = ADO.mapDirectionFlag
			And DO.mapActionCode = ADO.mapActionCode
			And DO.mapActionCode = 'T'
		Where	DO.mapJobID = @intJobID
			And DO.mapErrorCode Is Null

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varSPName, @varLogMsg

		/*******************************************************************************************
		Remove Division Transfers
		*******************************************************************************************/
		Set @varLogMsg = 'Error #89 - Remove Division Transfers'

		Update DO
			Set mapErrorCode = '39'
		From DataIOPayDedDetailAA DO
		Inner Join ArchiveDataIOPayDedDetailAA ADO
			ON	DO.mapJobID = ADO.mapJobID
			And DO.PayrollEmployeeID = ADO.PayrollEmployeeID
			And DO.Filler1 = ADO.Filler1
			And DO.mapDirectionFlag = ADO.mapDirectionFlag
		Where	DO.mapJobID = @intJobID
			And DO.BillGroupIdentifier != ADO.BillGroupIdentifier
			And DO.mapErrorCode Is Null

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varSPName, @varLogMsg

		/*******************************************************************************************
		Update Draw Amount & Record Count in DataIO header table
		*******************************************************************************************/
		Set @varLogMsg = 'Update Draw Amount & Record Count in DataIO header table.'

		Declare @intDrawAmtHdr AS Int
		Declare @intHdrRecordCnt AS Int

		Select @intDrawAmtHdr = Sum (Cast (PayrollEmployeeDrawAmount As Int))
		From DataIOPayDedDetailAA
		Where	mapJobID = @intJobID
			And mapActionCode Is Not Null
			And mapErrorCode Is Null
			And Filler1 = '1'

		Select @intHdrRecordCnt = Count(*)
		From DataIOPayDedDetailAA
		Where mapJobID = @intJobID
		And mapActionCode Is Not Null
		And mapErrorCode Is Null
		And Filler1 = '1'

		Update DataIOPayDedHeader
			Set PayrollEmployeeDrawAmtHdr = Right(Replicate('0', 13) + Cast(@intDrawAmtHdr As varchar), 13),
				PayrollInsuredCnt = Right(Replicate('0', 9) + Cast(@intHdrRecordCnt As varchar), 9),
				PayrollHdrRecordCnt = Right(Replicate('0', 9) + Cast(@intHdrRecordCnt As varchar), 9)
		Where mapJobID = @intJobID

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varSPName, @varLogMsg

		/*******************************************************************************************
		Update date formats in DataIO header table
		*******************************************************************************************/
		Set @varLogMsg = 'Update date formats in DataIO header table.'

		Exec sp_br_DataIO_ChangeDateFormat @intClientID, @intJobID, 'DataIOPayDedHeader', 'PayrollCycleDate', 994, 0
		Exec sp_br_DataIO_ChangeDateFormat @intClientID, @intJobID, 'DataIOPayDedHeader', 'PayrollBillFromDate', 994, 0
		Exec sp_br_DataIO_ChangeDateFormat @intClientID, @intJobID, 'DataIOPayDedHeader', 'PayrollBillToDate', 994, 0

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varSPName, @varLogMsg

	End Try

	Begin Catch
		Select @varSPName = OBJECT_NAME(@@PROCID)
		Select @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER() as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE() as varchar)
		Set @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')

		/*************************************************************************
		Log Error And Conclude Job Logging to mapDataProcessorMonitor
		*************************************************************************/
		Exec sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, 'Error', @varMessage, 0,0
		RaisError(@varMessage, 16, 1)
	End Catch
End
GO


Exec dba.StageToDBO
Go