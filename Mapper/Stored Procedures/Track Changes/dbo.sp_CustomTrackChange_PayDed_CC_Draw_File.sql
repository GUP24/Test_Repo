Create Procedure stage.sp_CustomTrackChange_PayDed_CC_Draw_File (
	@intClientID as int,
	@intJobID as int,
	@intLogLoadID as int,
	@intTestMode as int,
	@intAuditMode as int,
	@intTrackChanges as int)

As Begin

/******************************************************************
Purpose : This proc will map extracted data for PayDed Type CC files

Inputs : ClientID
JobID
LoadLogID
TestMode
AuditMode
TrackChanges

Returns : None

Authors : Sean Macklin 06-Nov-2017

History :

Notes :

*******************************************************************/
	Begin Try
		Declare @intError int
		Declare @varMessage varchar(255)
		Declare @varSPName varchar(50)

		Declare @varLogMsg varchar(200)

		Set NoCount On

		Set @varSPName = OBJECT_NAME(@@PROCID)

		/******************************************************************
		Update PayrollRecordType to reflect mapActionCode
		*******************************************************************/	
		Set @varLogMsg = 'Update PayrollRecordType to Reflect mapActionCode'

		Update DataIOPayDedDetailCC
			Set PayrollRecordType = mapActionCode
		Where mapJobID = @intJobID

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varSPName, @varLogMsg


		/******************************************************************
		Update EmployeeDrawAmount to subtract termed SP amounts
		*******************************************************************/	
		Set @varLogMsg = 'Update EmployeeDrawAmount (Subtract Termed SP)'

		Update EE
		Set EE.PayrollEmployeeDrawAmount = Cast (EE.PayrollEmployeeDrawAmount AS money) - Cast (SP.PayrollEmployeeDrawAmount AS money)
		From DataIOPayDedDetailCC EE
		Inner Join DataIOPayDedDetailCC SP
			On	EE.mapJobID = SP.mapJobID
			And EE.PayrollEmployeeID = SP.PayrollEmployeeID
			And EE.Filler1 = '1'
			And SP.Filler1 = '2'
			And SP.mapActionCode = 'T'
		Where EE.mapJobID = @intJobID

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varSPName, @varLogMsg
		
		/******************************************************************
		Update EmployeeDrawAmount to zero draw amount for terms
		*******************************************************************/	
		Set @varLogMsg = 'Update EmployeeDrawAmount (Zero for Terms)'

		Update DataIOPayDedDetailCC
			Set PayrollEmployeeDrawAmount = '0.00'
		Where	mapJobID = @intJobID
			And PayrollRecordType = 'T'

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Send Terms Once
		*******************************************************************/	
		Set @varLogMsg = 'Error #99 - Send Terms Once'

		Update DO
			Set mapErrorCode = '99'
		From DataIOPayDedDetailCC DO
		Inner Join ArchiveDataIOPayDedDetailCC ADO
			On	DO.mapJobID = ADO.mapJobID
			And DO.PayrollEmployeeID = ADO.PayrollEmployeeID
			And DO.PayrollEmployeeRecInd = ADO.PayrollEmployeeRecInd
			And DO.Filler2 = ADO.Filler2
			And DO.mapDirectionFlag = ADO.mapDirectionFlag
			And DO.mapActionCode = ADO.mapActionCode
			And DO.mapActionCode = 'T'
		Where	DO.mapJobID = @intJobID
			And DO.mapErrorCode IS NULL

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Update mapErrorCode to omit spouse records
		*******************************************************************/	
		Set @varLogMsg = 'Update mapErrorCode to omit spouse records'

		Update SP
			Set SP.mapErrorCode = '2'
		From DataIOPayDedDetailCC EE
		Inner Join DataIOPayDedDetailCC SP
			On	EE.mapJobID = SP.mapJobID
			And EE.PayrollEmployeeID = SP.PayrollEmployeeID
			And EE.Filler1 = '1'
			And SP.Filler1 = '2'
		Where	EE.mapJobID = @intJobID
			And SP.mapErrorCode IS NULL

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Final Header Processing
		*******************************************************************/	
		Set @varLogMsg = 'Update Draw Amount & Record Count in DataIO header table.'

		Declare @intDrawAmtHdr money
		Declare @intHdrRecordCnt int
		Declare @varPayrollInvoice varchar(11), @recordCount int, @recordPositiOn int

		Create Table #tmp(recordPositiOn int identity(1,1), PayrollInvoice varchar(11))

		Insert Into #tmp(PayrollInvoice)
		Select '099500-0001' Union All
		Select '099500-0002' Union All
		Select '099500-0003' Union All
		Select '099500-0004' Union All
		Select '099500-0005' Union All
		Select '099847-0001'

		Select @recordCount = count(*), @recordPositiOn = 1 From #tmp

		While (@recordPositiOn <= @recordCount)
		Begin
			Select @varPayrollInvoice = PayrollInvoice
			From #tmp
			Where recordPositiOn = @recordPosition

			Select @intDrawAmtHdr = Sum (Cast(PayrollEmployeeDrawAmount AS money))
			From DataIOPayDedDetailCC
			Where	mapJobID = @intJobID
				And mapErrorCode IS NULL
				And Filler2 = @varPayrollInvoice

			Select @intHdrRecordCnt = Count(*)
			From DataIOPayDedDetailCC
			Where	mapJobID = @intJobID
				And mapErrorCode IS NULL
				And Filler2 = @varPayrollInvoice

			Update DataIOPayDedHeader
				Set PayrollEmployeeDrawAmtHdr = @intDrawAmtHdr,
					PayrollInsuredCnt = @intHdrRecordCnt,
					PayrollHdrRecordCnt = @intHdrRecordCnt
			Where	mapJobID = @intJobID
				And mapErrorCode IS NULL
				And PayrollInvoice = @varPayrollInvoice

			Set @recordPositiOn = @recordPositiOn + 1
		End

		Drop Table #tmp

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varSPName, @varLogMsg


		Set @varLogMsg = 'Update date formats in DataIO header table.'

		Exec sp_br_DataIO_ChangeDateFormat @intClientID, @intJobID, 'DataIOPayDedHeader', 'PayrollCycleDate', 994, 0
		Exec sp_br_DataIO_ChangeDateFormat @intClientID, @intJobID, 'DataIOPayDedHeader', 'PayrollBillFromDate', 994, 0
		Exec sp_br_DataIO_ChangeDateFormat @intClientID, @intJobID, 'DataIOPayDedHeader', 'PayrollBillToDate', 994, 0

		Exec sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varSPName, @varLogMsg

	End Try

	Begin Catch
		 Select @varSPName = OBJECT_NAME(@@PROCID)
		 
		 -- Store the Error Message in the var 
		 Select @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER() as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE() as varchar) 
		 
		 --This will Raise the Error with the SP Name :: Error Message Set Above 
		 Set @varMessage = @varSPName + ' :: ' + ISNull(@varMessage,'') 
		 
		 /************************************************************************* 
		 Log Error And Conclude Job Logging to mapDataProcessorMonitor 
		 *************************************************************************/ 
		 Exec sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, 'Error', @varMessage, 0,0 
		 
		 RaisError(@varMessage, 16, 1) 
	End Catch

End
Go

Exec dba.StageToDbo
GO
