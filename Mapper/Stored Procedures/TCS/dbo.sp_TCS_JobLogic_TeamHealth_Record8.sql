Create Procedure stage.sp_TCS_JobLogic_TeamHealth_Record8 (
	@intClientID as int,
	@intJobID as int,
	@intSystemID as int,
	@intJobRunLogID as int,
	@intTestMode as int,
	@intAuditMode as int,
	@intTrackChanges as int)

As Begin

	/******************************************************************
	Purpose : This Proc will run job-specific logic for the Record8 for Team Health


	Inputs : ClientID
	JobID:	7530
	TestMode
	AuditMode
	TrackChanges

	Returns : None

	Authors : Huse 9/16/2020

	History : 
			
	Notes :

	*******************************************************************/

	Declare @intError int
	Declare @varMessage varchar(255)
	Declare @varSPName varchar(50)

	Declare @varStoredProc varchar(200)
	Declare @varLogMsg varchar(500)
	Declare @vcRegValue varchar(255)
	Declare @dteRunDate datetime

	/*
	Declare @intClientID int
	Declare @intJobID int
	Declare @intJobRunLogID int
	Declare @intTestMode int
	Declare @intAuditMode int
	Declare @intTrackChanges int

	SET @intClientID = 22129
	SET @intJobID = 5250
	SET @intJobRunLogID = -1
	SET @intTestMode = 1
	SET @intAuditMode = 0
	SET @intTrackChanges = 0
	*/
	
	Set @varStoredProc = object_name(@@procid)

	Begin Try
	
	/********************************************************************************************
	Create detail records
	********************************************************************************************/
	Set @varLogMsg = 'Create detail records'

		          
	Insert Into DataIOGeneric (                        
	 mapJobID,                        
	 mapJobRunLogID,                        
	 mapDirectionFlag,                        
	 mapSystemID,                        
	 mapClientID,                        
	 mapRecordType,                        
	 mapActionCode,                        
	 mapErrorCode,                        
	 KeyField1,                        
	 KeyField2,                        
	 KeyField3
	,Field1
	,Field2
	,Field3
	,Field4
	,Field5
	,Field6
	)
	Select Distinct                      
	 @intJobID,              -- mapJobID                      
	 @intJobRunLogID,            -- mapJobRunLogID          
	 0,                -- mapDirectionFlag                      
	 @intSystemID,             -- mapSystemID                      
	 @intClientID,             -- mapClientID                                 
	 'DT',               -- mapRecordType                                   
	 NULL,               -- mapActionCode                      
	 NULL,               -- mapErrorCode                
	 FML.Field2,
	FML.Field2,
	FML.Field2,
	'08',
	'330949124',
	FML.Field1,
	isnull(FML.Field2, Cov.Field2),
	isnull(FML.Field33, Cov.Field44),
	isnull(FML.Field34, Cov.Field45)

	From DataIOGeneric FML 	
		inner join DataIOGeneric_1 Cov
			on FML.mapJobID = Cov.mapJobID
				and fml.field1 = cov.field1
	where FML.field1 != 'EE SSN'
	and FML.mapjobid = @intJobID

	union

		Select Distinct                      
	 @intJobID,              -- mapJobID                      
	 @intJobRunLogID,            -- mapJobRunLogID          
	 0,                -- mapDirectionFlag                      
	 @intSystemID,             -- mapSystemID                      
	 @intClientID,             -- mapClientID                                 
	 'DT',               -- mapRecordType                                   
	 NULL,               -- mapActionCode                      
	 NULL,               -- mapErrorCode                
	 FML.Field2,
	FML.Field2,
	FML.Field2,
	'08',
	'330949124',
	FML.Field1,
	FML.Field2,
	FML.Field33,
	FML.Field34

	From DataIOGeneric FML 	
	where FML.field1 != 'EE SSN'
	and FML.mapjobid = @intJobID
		and not exists (select *
					from DataIOGeneric_1 Cov
					where Cov.mapJobID = FML.mapJobID
						and FML.Field1 = Cov.Field1)

	union

	Select Distinct                      
	 @intJobID,              -- mapJobID                      
	 @intJobRunLogID,            -- mapJobRunLogID          
	 0,                -- mapDirectionFlag                      
	 @intSystemID,             -- mapSystemID                      
	 @intClientID,             -- mapClientID                                 
	 'DT',               -- mapRecordType                                   
	 NULL,               -- mapActionCode                      
	 NULL,               -- mapErrorCode                
	 Cov.Field2,
	Cov.Field2,
	Cov.Field2,
	'08',
	'330949124',
	Cov.Field1,
	Cov.Field2,
	Cov.Field44,
	Cov.Field45

	From DataIOGeneric_1 Cov
	where Cov.field1 != 'EE SSN'
	and Cov.mapjobid = @intJobID
	and not exists (select *
					from DataIOGeneric FML
					where Cov.mapJobID = FML.mapJobID
						and FML.Field1 = Cov.Field1)

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 


	End Try
	
	Begin Catch
	
	--Get the SP Name from the SysObjects Table
	Select @varSPName = object_name(@@procid)

	-- Store the Error Message in the var
	Select @varMessage =
	Case @intError
		When 10 Then 'Error at ' + @varLogMsg
		Else 'General Error at #' + Cast(@intError as varchar)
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
