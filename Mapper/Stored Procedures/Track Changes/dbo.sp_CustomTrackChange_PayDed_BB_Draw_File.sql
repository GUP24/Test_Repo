Create Procedure stage.sp_CustomTrackChange_PayDed_BB_Draw_File (
	@intClientID as int,
	@intJobID as int,
	@intLogLoadID as int,
	@intTestMode as int,
	@intAuditMode as int,
	@intTrackChanges as int)

As Begin

/******************************************************************
Purpose : This proc will map extracted data for PayDed Type BB files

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
		Declare @varSPName varchar(200)
		Declare @varLogMsg varchar(200)
		Declare @vcRegValue varchar(255)

		Set NoCount On

		Set @varSPName = OBJECT_NAME(@@PROCID)

		Declare @bDecimals BIT = 0

		Exec sp_mapGetDBRegValue @intClientID,
								@intJobID,
								'PayDed_DrawAmount_Decimals',
								@vcRegValue Output

		If ISNull(@vcRegValue,0) = 1
		Begin
			Set @bDecimals = 1
		End

		/******************************************************************
		Update PayrollRecordType to reflect mapActionCode
		*******************************************************************/	
		Set @varLogMsg = 'Update PayrollRecordType to Reflect mapActionCode'

		Update DataIOPayDedDetailBB
			Set PayrollRecordType = mapActionCode
		Where mapJobID = @intJobID

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Update EmployeeDrawAmount to subtract termed SP amounts
		*******************************************************************/	
		Set @varLogMsg = 'Update EmployeeDrawAmount (Subtract Termed SP)'

		Update EE
			Set EE.PayrollEmployeeDrawAmount = CAST(EE.PayrollEmployeeDrawAmount AS money) - CAST(SP.PayrollEmployeeDrawAmount AS money)
		From DataIOPayDedDetailBB EE
		Inner Join DataIOPayDedDetailBB SP
			On	EE.mapJobID = SP.mapJobID
			And	EE.PayrollEmployeeID = SP.PayrollEmployeeID
			And	EE.Filler1 = '1'
			And	SP.Filler1 = '2'
			And	SP.mapActionCode = 'T'
		Where EE.mapJobID = @intJobID

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Update EmployeeDrawAmount to zero draw amount for terms
		*******************************************************************/	
		Set @varLogMsg = 'Update EmployeeDrawAmount (Zero for Terms)'

		Update DataIOPayDedDetailBB
			Set PayrollEmployeeDrawAmount = Case @bDecimals
												When 1 Then '0.00'
												Else '0'
											End
		Where	mapJobID = @intJobID
			And	PayrollRecordType = 'T'

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varSPName, @varLogMsg


		/******************************************************************
		Send Terms Once
		*******************************************************************/	
		Set @varLogMsg = 'Error #99 - Send Terms Once'

		Update DO
			Set mapErrorCode = '99'
		From DataIOPayDedDetailBB DO
		Inner Join ArchiveDataIOPayDedDetailBB ADO
			ON	DO.mapJobID = ADO.mapJobID
			And	DO.PayrollEmployeeID = ADO.PayrollEmployeeID
			And	DO.Filler1 = ADO.Filler1
			And	DO.Filler2 = ADO.Filler2
			And	DO.mapDirectionFlag = ADO.mapDirectionFlag
			And	DO.mapActionCode = ADO.mapActionCode
			And	DO.mapActionCode = 'T'
		Where	DO.mapJobID = @intJobID
			And	DO.mapErrorCode Is Null

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varSPName, @varLogMsg


		/******************************************************************
		Update mapErrorCode to omit spouse records
		*******************************************************************/	
		Set @varLogMsg = 'Update mapErrorCode to omit spouse records'

		Update SP
			Set SP.mapErrorCode = '2'
		From DataIOPayDedDetailBB EE
		Inner Join DataIOPayDedDetailBB SP
			On	EE.mapJobID = SP.mapJobID
			And EE.PayrollEmployeeID = SP.PayrollEmployeeID
			And EE.Filler1 = '1'
			And SP.Filler1 = '2'
		Where	EE.mapJobID = @intJobID
			And SP.mapErrorCode Is Null

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varSPName, @varLogMsg


		/******************************************************************
		Zero Pad fields per registry key
		*******************************************************************/	
		Exec sp_mapGetDBRegValue @intClientID,
								@intJobID,
								'PayDed_ZeroPad',
								@vcRegValue Output

		If ISNull(@vcRegValue,0) = 1
		Begin
			Exec sp_br_DataIO_ZeroPad_For_Job @intJobID
			Exec sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varSPName, @varLogMsg
		End

	End Try

	Begin Catch
		 Select @varSPName = OBJECT_NAME(@@PROCID)
		 
		 -- Store the Error Message in the var 
		 Select @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER() as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE() as varchar) 
		 
		 --This will Raise the Error with the SP Name :: Error Message Set Above 
		 Set @varMessage = @varSPName + ' :: ' + ISNull(@varMessage,'') 
		 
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
