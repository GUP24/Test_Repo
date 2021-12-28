Create Procedure stage.sp_TCS_JobLogic_NOYO (
	@intClientID as int,
	@intJobID as int,
	@intSystemID as int,
	@intJobRunLogID as int,
	@intTestMode as int,
	@intAuditMode as int,
	@intTrackChanges as int)

As Begin

	/******************************************************************
	Purpose : This Proc will run job-specific logic for the Record8 for NOYO


	Inputs : ClientID
	JobID:	7530
	TestMode
	AuditMode
	TrackChanges

	Returns : None

	Authors : Huse 4/26/2021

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

		          
	Insert Into DataIOGeneric_300 (                        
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
	,Field7
	,Field8
	,Field9
	,Field10
	,Field11
	,Field12
	,Field13
	,Field14
	,Field15
	,Field16
	,Field17
	,Field18
	,Field19
	)
	Select Distinct                      
	 @intJobID,              -- mapJobID                      
	 @intJobRunLogID,            -- mapJobRunLogID          
	 0,                -- mapDirectionFlag                      
	 @intSystemID,             -- mapSystemID                      
	 @intClientID,             -- mapClientID                                 
	 'H',               -- mapRecordType                                   
	 NULL,               -- mapActionCode                      
	 NULL,               -- mapErrorCode                
	 'H' + Field1,
	 'H' + Field1,
	 1,
	 Field1,
	 Field2,
	 Field3,
	 Field4,
	 Field5,
	 Field6,
	 Field7,
	 Field8,
	 Field9,
	 Field10,
	 Field11,
	 Field12,
	 Field13,
	 Field14,
	 Field15,
	 Field16,
	 Field17,
	 Field1,
	 Field1
	From DataIOGeneric_1 
	where mapjobid = @intJobID

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 


		          
	Insert Into DataIOGeneric_300 (                        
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
	,Field20
	,Field21
	,Field22
	,Field23
	,Field24
	,Field25
	,Field26
	,Field27
	,Field28
	,Field29
	,Field30
	,Field31
	,Field32
	,Field33
	,Field34
	)
	Select Distinct                      
	 @intJobID,              -- mapJobID                      
	 @intJobRunLogID,            -- mapJobRunLogID          
	 0,                -- mapDirectionFlag                      
	 @intSystemID,             -- mapSystemID                      
	 @intClientID,             -- mapClientID                                 
	 'E',               -- mapRecordType                                   
	 NULL,               -- mapActionCode                      
	 NULL,               -- mapErrorCode                
	 'E' + Field1,
	 'E' + Field1,
	 2,
	 Field1,
	 Field2,
	 Field3,
	 Field4,
	 Field5,
	 Field6,
	 Field7,
	 Field8,
	 Field9,
	 Field10,
	 Field11,
	 Field12,
	 Field13,
	 Field14,
	 Field1
	From DataIOGeneric_3 
	where mapjobid = @intJobID

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

	      
	Insert Into DataIOGeneric_300 (                        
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
	,Field35
	,Field36
	,Field37
	,Field38
	,Field39
	,Field40
	,Field41
	,Field42
	,Field43
	)
	Select Distinct                      
	 @intJobID,              -- mapJobID                      
	 @intJobRunLogID,            -- mapJobRunLogID          
	 0,                -- mapDirectionFlag                      
	 @intSystemID,             -- mapSystemID                      
	 @intClientID,             -- mapClientID                                 
	 'P',               -- mapRecordType                                   
	 NULL,               -- mapActionCode                      
	 NULL,               -- mapErrorCode                
	 'P' + Field1,
	 'P' + Field1,
	 3,
	 Field1,
	 Field2,
	 Field3,
	 Field4,
	 Field5,
	 Field6,
	 Field7,
	 Field8,
	 Field9
	From DataIOGeneric_5 
	where mapjobid = @intJobID

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 


	Insert Into DataIOGeneric_300 (                        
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
	,Field44
	,Field45
	,Field46
	,Field47
	,Field48
	,Field49
	,Field50
	,Field51
	,Field52
	,Field53
	,Field54
	,Field55
	,Field56
	,Field57
	,Field58
	,Field59
	,Field60
	,Field61
	,Field62
	,Field63
	,Field64
	,Field65
	,Field66
	,Field67
	,Field68
	,Field69
	,Field70
	)
	Select Distinct                      
	 @intJobID,              -- mapJobID                      
	 @intJobRunLogID,            -- mapJobRunLogID          
	 0,                -- mapDirectionFlag                      
	 @intSystemID,             -- mapSystemID                      
	 @intClientID,             -- mapClientID                                 
	 'M',               -- mapRecordType                                   
	 NULL,               -- mapActionCode                      
	 NULL,               -- mapErrorCode                
	 'M' + Field1,
	 'M' + Field1,
	 2,
	Field1,
	Field2,
	Field3,
	Field4,
	Field5,
	Field6,
	Field7,
	Field8,
	Field9,
	Field10,
	Field11,
	Field12,
	Field13,
	Field14,
	Field15,
	Field16,
	Field17,
	Field18,
	Field19,
	Field20,
	Field21,
	Field22,
	Field23,
	Field24,
	Field25,
	Field1,
	Field1
	From DataIOGeneric_200 
	where mapjobid = @intJobID

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 


	Insert Into DataIOGeneric_300 (                        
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
	,Field71
	,Field72
	,Field73
	,Field74
	,Field75
	,Field76
	,Field77
	,Field78
	)
	Select Distinct                      
	 @intJobID,              -- mapJobID                      
	 @intJobRunLogID,            -- mapJobRunLogID          
	 0,                -- mapDirectionFlag                      
	 @intSystemID,             -- mapSystemID                      
	 @intClientID,             -- mapClientID                                 
	 'MC',               -- mapRecordType                                   
	 NULL,               -- mapActionCode                      
	 NULL,               -- mapErrorCode                
	 'MC' + Field1,
	 'MC' + Field1,
	 3,
	Field1,
	Field2,
	Field3,
	Field4,
	Field5,
	Field6,
	Field7,
	Field8
	From DataIOGeneric
	where mapjobid = @intJobID

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 


	Insert Into DataIOGeneric_300 (                        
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
	,Field79
	,Field80
	,Field81
	,Field82
	,Field83
	,Field84
	,Field85
	,Field86
	,Field87
	,Field88
	,Field89
	,Field90
	,Field91
	,Field92
	,Field93
	,Field94
	,Field95
	)
	Select Distinct                      
	 @intJobID,              -- mapJobID                      
	 @intJobRunLogID,            -- mapJobRunLogID          
	 0,                -- mapDirectionFlag                      
	 @intSystemID,             -- mapSystemID                      
	 @intClientID,             -- mapClientID                                 
	 'MD',               -- mapRecordType                                   
	 NULL,               -- mapActionCode                      
	 NULL,               -- mapErrorCode                
	 'MD' + Field1,
	 'MD' + Field1,
	 3,
	Field1,
	Field2,
	Field3,
	Field4,
	Field5,
	Field6,
	Field7,
	Field8,
	Field9,
	Field10,
	Field11,
	Field12,
	Field13,
	Field14,
	Field15,
	Field16,
	Field1
	From DataIOGeneric_Best
	where mapjobid = @intJobID

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 


	Insert Into DataIOGeneric_300 (                        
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
	,Field96
	,Field97
	,Field98
	,Field99
	,Field100
	,Field101
	,Field102
	)
	Select Distinct                      
	 @intJobID,              -- mapJobID                      
	 @intJobRunLogID,            -- mapJobRunLogID          
	 0,                -- mapDirectionFlag                      
	 @intSystemID,             -- mapSystemID                      
	 @intClientID,             -- mapClientID                                 
	 'DC',               -- mapRecordType                                   
	 NULL,               -- mapActionCode                      
	 NULL,               -- mapErrorCode                
	 'DC' + Field1,
	 'DC' + Field1,
	 4,
	Field1,
	Field2,
	Field3,
	Field4,
	Field5,
	Field6,
	Field7
	From DataIOGeneric_MoveIt
	where mapjobid = @intJobID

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
