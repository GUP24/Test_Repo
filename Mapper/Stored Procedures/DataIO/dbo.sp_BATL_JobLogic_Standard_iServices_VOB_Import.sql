Create Procedure stage.sp_BATL_JobLogic_Standard_iServices_VOB_Import
(
	@intClientID as int,
	@intJobID as int,
	@intSystemID as int,
	@intJobRunLogID as int,
	@intTestMode as int,
	@intAuditMode as int,
	@intTrackChanges as int
)

As Begin

	/******************************************************************
	Purpose : This Proc will run logic for standard iServices VOB files

	Inputs : ClientID
	JobID
	TestMode
	AuditMode
	TrackChanges

	Returns : None

	Authors : Sean Macklin 27-Feb-2017

	History :

	Notes :

	*******************************************************************/

	Declare @intError int
	Declare @varMessage varchar(255)
	Declare @varSPName varchar(50)

	Declare @varStoredProc varchar(200)
	Declare @varLogMsg varchar(500)
	Declare @vcRegValue varchar(255)
	Declare @varChangesOnly varchar(255)
	Declare @VBUseChangeView varchar(255)

	/*
	Declare @intClientID int
	Declare @intJobID int
	Declare @intJobRunLogID int
	Declare @intTestMode int
	Declare @intAuditMode int
	Declare @intTrackChanges int
	Declare @intSystemID int

	Set @intClientID = 30000
	Set @intJobID = 2364
	Set @intJobRunLogID = -1
	Set @intTestMode = 1
	Set @intAuditMode = 0
	Set @intTrackChanges = 0
	Set @intSystemID = 3

	Exec sp_BATL_JobLogic_Standard_iServices_VOB_Import
	@intClientID ,
	@intJobID ,
	@intSystemID ,
	@intJobRunLogID ,
	@intTestMode ,
	@intAuditMode ,
	@intTrackChanges
	*/

	Set @varStoredProc = 'sp_BATL_JobLogic_Standard_iServices_VOB_Import'

	Begin Try

		/*************************************************************************
		For full files, include terms by clearing the error code that is Set in
		sp_DataIO_Move_VolDM_to_DataIO_Policy_Change
		*************************************************************************/
		Set @varLogMsg = 'Include Terms for Full Files'

		Exec sp_mapGetDBRegValue @intClientID,
								@intJobID,
								'VBChangesOnly',
								@varChangesOnly OUTPUT

		If (@varChangesOnly = '0')
		Begin
			Update D
				Set mapErrorCode = NULL
			From DataIOCaseCustomizationChange D
			Where	D.mapJobID = @intJobID
				And	D.mapErrorCode = 98
				And	D.ChangeCode_PolicyLevel = 'D'
		End

		Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar,@@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Get Use Change View Flag
		*************************************************************************/
		Set @varLogMsg = 'Get Use Change View Flag'

		Exec sp_mapGetDBRegValue @intClientID,
								@intJobID,
								'VBUseChangeView',
								@VBUseChangeView OUTPUT

		Set @varLogMsg = @varLogMsg + ' - ' + @VBUseChangeView
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Dynamic Mapping
		*************************************************************************/
		Set @varLogMsg = 'Dynamic Mapping'

		If @VBUseChangeView = '1'
		Begin
			Exec sp_br_DataIO_DynamicMapping @intClientID,
											@intJobID,
											@intSystemID,
											@intJobRunLogID,
											2
			Set @varLogMsg = 'Dynamic Mapping - Change File'
		End
		Else
		Begin
			Exec sp_br_DataIO_DynamicMapping @intClientID,
											@intJobID,
											@intSystemID,
											@intJobRunLogID,
											3
			Set @varLogMsg = 'Dynamic Mapping - Current File'
		End

		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************
		 Clear Name & SSN If not first row
		*******************************************************************/	
		Set @varLogMsg = 'Clear Name & SSN If not first row'

		Update MD
			Set Field100 = DO.SortOrder
		From DataIOGenericAccordware MD
		Inner Join (Select
						DO2.KeyField1,
						DO2.KeyField2,
						DO2.KeyField3,
						Row_Number() Over (Partition By KeyField1, KeyField2 Order By Field29) As SortOrder
					From DataIOGenericAccordware DO2
					Where DO2.mapjobid = @intJobID) DO
				On	DO.KeyField1 = MD.KeyField1
				And	DO.KeyField2 = MD.KeyField2
				And DO.KeyField3 = MD.KeyField3
		Where mapjobid = @intJobID

		Update DO
			Set Field1 = '',
			Field2 = ''
		From DataIOGenericAccordware DO
		Where DO.mapJobID = @intJobID
			And Field100 <> 1

		Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar,@@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
			
	End Try

	Begin Catch
		 --Get the SP Name 
		 SELECT @varSPName = OBJECT_NAME(@@PROCID) 
		 
		 -- Store the Error Message in the var 
		 Select @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER() as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE() as varchar) 
		 
		 --This will Raise the Error with the SP Name :: Error Message Set Above 
		 Set @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'') 
		 
		 /************************************************************************* 
		 Log Error and Conclude Job Logging to mapDataProcessorMonitor 
		 *************************************************************************/ 
		 Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0,0 
		 
		 RaisError(@varMessage, 16, 1) 
	End Catch

End

go
dba.stagetodbo
go
