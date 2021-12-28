Create Procedure stage.sp_JobLogic_PayDed_CC_Draw_File (
	@intClientID as int,
	@intJobID as int,
	@intSystemID as int,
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
		Declare @varSPName varchar(200)
		Declare @varLogMsg varchar(200)

		Set NoCount On

		Set @varSPName = OBJECT_NAME(@@PROCID)

		/******************************************************************
		 Update EmployeeDrawAmount to add decimals
		*******************************************************************/	
		Set @varLogMsg = 'Update EmployeeDrawAmount (Add Decimals)'

		Update DataIOPayDedDetailCC
			Set PayrollEmployeeDrawAmount = CONVERT(money, Cast(PayrollEmployeeDrawAmount AS money)/100)
		Where mapJobID = @intJobID

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varSPName, @varLogMsg

		/******************************************************************
		 Update EmployeeDrawAmount to combine EE & SP amounts
		*******************************************************************/	
		Set @varLogMsg = 'Update EmployeeDrawAmount (Combine EE & SP)'

		Update EE
			Set EE.PayrollEmployeeDrawAmount = Cast(EE.PayrollEmployeeDrawAmount As money) + Cast(SP.PayrollEmployeeDrawAmount As money),
				EE.PayrollSpouseEffDate = SP.PayrollSpouseEffDate,
				EE.PayrollEmployeeRecInd = SP.PayrollEmployeeRecInd
		From DataIOPayDedDetailCC EE
		Inner Join DataIOPayDedDetailCC SP
			On	EE.mapJobID = SP.mapJobID
			And	EE.PayrollEmployeeID = SP.PayrollEmployeeID
			And	EE.Filler1 = '1'
			And	SP.Filler1 = '2'
		Where EE.mapJobID = @intJobID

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
			And	EE.PayrollEmployeeID = SP.PayrollEmployeeID
			And	EE.Filler1 = '1'
			And	SP.Filler1 = '2'
		Where EE.mapJobID = @intJobID

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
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
Go