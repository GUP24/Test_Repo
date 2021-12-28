Create Procedure stage.sp_TCS_JobLogic_Crocs_T01 (
	@intClientID as int,
	@intJobID as int,
	@intSystemID as int,
	@intJobRunLogID as int,
	@intTestMode as int,
	@intAuditMode as int,
	@intTrackChanges as int)

As Begin

	/******************************************************************
	Purpose : This Proc will run job-specific logic for the TCS feed for Crocs

	Inputs : ClientID
	JobID
	TestMode
	AuditMode
	TrackChanges

	Returns : None

	Authors : Jay Buckley April 1, 2020 TASK0387707

	History : 
				
	Notes :

	*******************************************************************/

	Declare @intError int
	Declare @varMessage varchar(255)
	Declare @varSPName varchar(50)

	Declare @varStoredProc varchar(200)
	Declare @varLogMsg varchar(500)
	Declare @vcRegValue varchar(255)

	/*
	Declare @intClientID int
	Declare @intJobID int
	Declare @intJobRunLogID int
	Declare @intTestMode int
	Declare @intAuditMode int
	Declare @intTrackChanges int

	SET @intClientID = 22074
	SET @intJobID = 4110
	SET @intJobRunLogID = -1
	SET @intTestMode = 1
	SET @intAuditMode = 0
	SET @intTrackChanges = 0
	*/
	
	Set @varStoredProc = 'sp_TCS_JobLogic_Crocs_T01'

	Begin Try
	
	
	/*****************************************************************************
     Error out Headers and create a new one
    ******************************************************************************/
	SET @varLogMsg = 'Error Header'          
	UPDATE H            
		SET mapErrorCode = '99'            
	FROM DataIOTCSHeader H            
	WHERE mapClientID = @intClientID            
		and mapJobID = @intJobID            
  		and mapDirectionFlag = 0
	/* Create a record for the Physical mapRecordType */
	INSERT INTO DataIOTCSHeader
	   (mapDataChangeDate
	   ,mapJobID
	   ,mapJobRunLogID
	   ,mapDirectionFlag
	   ,mapSystemID
	   ,mapClientID
	   ,mapRecordType
	   ,mapActionCode
	   ,mapErrorCode
	   ,RecordType
	   ,ProcessDateTime
	   ,CustomerNumber
	   ,CustomerName
	   ,EnrollmentType
	   ,FileVersion)
	select GetDate() ,
		@intJobID ,
		@intJobRunLogID ,
		0,
		@intSystemID ,
		@intClientID ,
		null,
		null ,
		null ,
		'01' ,
		CONVERT(varchar(26), CURRENT_TIMESTAMP, 121) + '000' ,
		(Select SourceExternalID From mapEmployers Where mapEmployersID = @intClientID) ,
		(Select EmployerName From mapEmployers Where mapEmployersID = @intClientID) ,
		'1',
		'2020V001-MAPPER'
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

	/******************************************************************          
	  Update Demo to remove duplicates          
	*******************************************************************/           
	SET @varLogMsg = 'Update Demo - remove dups'
	Update DataIOTCSDemo 
		SET mapErrorCode=99 
	WHERE maprecordID IN(
		SELECT A.maprecordID FROM  DataIOTCSDemo A
			JOIN DataIOTCSDemo B ON A.employeeid=B.employeeid
				AND A.mapDirectionFlag=B.mapDirectionFlag
				AND A.recordtype=B.recordtype
				AND A.mapjobid=B.mapjobid
		WHERE A.mapDirectionFlag=0
			AND A.recordtype='02'
			AND A.maprecordID<B.maprecordID
			AND A.mapjobid=@intJobID)
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
	
	/******************************************************************          
	  Update Demo to change EmplyeeTobaccoUse, MaritalStatus and EmploymentStatus        
	*******************************************************************/           
	SET @varLogMsg = 'Update Demo - set EETobacoUse, MaritalStatus & EmploymentStatus'
	Update DataIOTCSDemo 
		SET EmployeeTobaccoUse = NULL,
			MaritalStatus =
				Case 
					When MaritalStatus IN ('DIV', 'MAR', 'SGL', 'WID', 'UNK') Then MaritalStatus
						Else 'UNK'
				End,
			EmploymentStatus =
				Case 
					When EmploymentStatus IN ('LAY', 'DIS', 'ACT', 'LOA') THEN EmploymentStatus
						Else 'ACT'
				END
	WHERE mapjobid=@intJobID
		AND mapDirectionFlag=0
		AND mapErrorCode is NULL
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
	
	/******************************************************************          
	  Update Coverages to remove SP and Child info on Product 0822, 0824          
	*******************************************************************/           
	SET @varLogMsg = 'Update Coverage to remove Spouse & Child Info'
	Update DataIOTCSCoverage 
		Set SpouseIndicator = 
		CASE
			When Product = '0824' Then NULL
			ELSE SpouseIndicator
		END,
		SpouseEffectiveDateofCoverage = 
		CASE
			When Product = '0822' Then NULL
			ELSE SpouseEffectiveDateofCoverage
		END,
		SpouseTerminationDate =
		CASE
			When Product = '0822' Then NULL
			ELSE SpouseTerminationDate
		END,
		ChildEffectiveDateofCoverage =
		CASE
			When Product = '0822' Then NULL
			ELSE ChildEffectiveDateofCoverage
		END,
		ChildTerminationDate =
		CASE
			When Product = '0822' Then NULL
			ELSE ChildTerminationDate
		END
	WHERE mapjobid=@intJobID
		AND mapDirectionFlag=0
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 

	/******************************************************************          
	  Update Trailer to remove one
	*******************************************************************/           
	SET @varLogMsg = 'Update Trailer - to remove one'
	update DataIOTCSTrailer 
		SET mapErrorCode = 99
	WHERE mapClientID = @intClientID
		AND mapJobID=@intJobID
		AND mapDirectionFlag=0 
		AND mapRecordID not in (select max(mapRecordID) 
								from DataIOTCSTrailer 
								where mapDirectionFlag=0 
									and mapJobID=@intJobID)
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
	
	/******************************************************************                                                                        
	  Update Trailer Counts                                                                        
	*******************************************************************/    
	SET @varLogMsg = 'Update Trailer - Counts Update'
	EXEC sp_TCS_DataIO_Update_TrailerCounts @intClientID, @intJobID, @intJobRunLogID                                                
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg              	
	
	End Try
	
	Begin Catch
	
	--Get the SP Name from the SysObjects Table
	Select @varSPName = Name
	From SysObjects
	Where ID = @@PROCID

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
Go

Exec dba.stagetodbo
Go