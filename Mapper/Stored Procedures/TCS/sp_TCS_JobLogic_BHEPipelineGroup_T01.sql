Create Procedure [stage].[sp_TCS_JobLogic_BHEPipelineGroup_T01] (
	@intClientID as int,
	@intJobID as int,
	@intSystemID as int,
	@intJobRunLogID as int,
	@intTestMode as int,
	@intAuditMode as int,
	@intTrackChanges as int)

As Begin

	/******************************************************************
	Purpose : This Proc will run job-specific logic for the TCS feed for DominionRS (BHE Pipeline Group only)

	Inputs : ClientID
	JobID
	TestMode
	AuditMode
	TrackChanges

	Returns : None

	Authors : Gopala  10/29/2020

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

	SET @intClientID = 20019
	SET @intJobID = 1449
	SET @intJobRunLogID = -1
	SET @intTestMode = 1
	SET @intAuditMode = 0
	SET @intTrackChanges = 0
	*/
	
	Set @varStoredProc = 'sp_TCS_JobLogic_BHEPipelineGroup_T01'

	Begin Try
	
	/******************************************************************          
	  Update Timestamp in Header          
	*******************************************************************/           
	SET @varLogMsg = 'Update Header - Error Non Dominion Header'
	UPDATE Header  
  	Set mapErrorCode = 99  
 		FROM DataIOTCSHeader Header  
 		WHERE Header.mapClientID = @intClientID
 			AND Header.mapJobID = @intJobID  
  			AND Header.mapDirectionFlag = 0  
  			AND Header.CustomerName <> 'Dominion Energy Services, Inc.'
  	EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
         
	SET @varLogMsg = 'Update Header - Timestamp Update'
	UPDATE Header1           
	SET ProcessDateTime = CONVERT(varchar(26), CURRENT_TIMESTAMP, 121) + '000',
	    CustomerNumber = '330951652',
	    CustomerName = 'BHE Pipeline Group, LLC'
		FROM DataIOTCSHeader Header1          
		WHERE Header1.mapClientID = @intClientID          
	 		AND Header1.mapJobID = @intJobID          
	 		AND Header1.mapDirectionFlag = 0
	EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg      
	
	/******************************************************************                                                                        
	  Extract BHE Employee records                                                                        
	*******************************************************************/    
	Set @varLogMsg = 'Extract BHE Employees'
	
		SELECT DISTINCT c.EmployeeID into #tmpBHE
		FROM DataIOTCSCoverage c
		where c.mapJobID = @intJobID
		AND c.mapDirectionFlag = 0
		AND c.Policy in ('00693857','00693858')
		
		INSERT INTO #tmpBHE (EmployeeID)
		SELECT DISTINCT f.EmployeeID 
		FROM DataIOTCSFMLA2 f
		where f.mapJobID = @intJobID
		AND f.mapDirectionFlag = 0
		AND f.ReportingGroup in
		(
		'029111',
		'029112',
		'029210',
		'029310',
		'029411',
		'029512',
		'029811',
		'029812'
		)
		AND f.EmployeeID NOT IN (SELECT EmployeeID FROM #tmpBHE)
		
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

	
	/******************************************************************                                                                        
	  Error out Dominion RS records                                                                        
	*******************************************************************/    
	Set @varLogMsg = 'Error out BHE Coverage'

	UPDATE c
	SET mapErrorCode = 99
	FROM DataIOTCSCoverage c
	where c.mapJobID = @intJobID
	AND c.mapDirectionFlag = 0
	AND c.EmployeeID NOT IN (SELECT EmployeeID FROM #tmpBHE)

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 


	Set @varLogMsg = 'Error out BHE Demo'

	UPDATE d
	SET mapErrorCode = 99
	FROM DataIOTCSDemo d
	where d.mapJobID = @intJobID
	AND d.mapDirectionFlag = 0
	AND d.EmployeeID NOT IN (SELECT EmployeeID FROM #tmpBHE)

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
    
	Set @varLogMsg = 'Error out BHE FMLA1'

	UPDATE f1
	SET mapErrorCode = 99
	FROM DataIOTCSFMLA1 f1
	where f1.mapJobID = @intJobID
	AND f1.mapDirectionFlag = 0
	AND f1.EmployeeID NOT IN (SELECT EmployeeID FROM #tmpBHE)


	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

	Set @varLogMsg = 'Error out BHE FMLA2'

	UPDATE f2
	SET mapErrorCode = 99
	FROM DataIOTCSFMLA2 f2
	where f2.mapJobID = @intJobID
	AND f2.mapDirectionFlag = 0
	AND f2.EmployeeID NOT IN (SELECT EmployeeID FROM #tmpBHE)

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
	
	/******************************************************************                                                                        
	  Update new Customer Number                                                                      
	*******************************************************************/    

	SET @varLogMsg = 'Update customer number with BHE '

	UPDATE demo           
	SET CustomerNumber = '330951652'
		FROM DataIOTCSDemo demo          
		WHERE demo.mapClientID = @intClientID          
			AND demo.mapJobID = @intJobID          
			AND demo.mapDirectionFlag = 0
	EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg          
	
	SET @varLogMsg = 'Update cov '
	UPDATE cov           
	SET CustomerNumber = '330951652'
		FROM DataIOTCSCoverage cov          
		WHERE cov.mapClientID = @intClientID          
			AND cov.mapJobID = @intJobID          
			AND cov.mapDirectionFlag = 0
	EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg          
	
	SET @varLogMsg = 'Update FMLA1 '
	UPDATE fmla1           
	SET CustomerNumber = '330951652'
		FROM DataIOTCSFMLA1 fmla1          
		WHERE fmla1.mapClientID = @intClientID          
			AND fmla1.mapJobID = @intJobID          
			AND fmla1.mapDirectionFlag = 0
	EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg          
	
	SET @varLogMsg = 'Update FMLA2 '
	UPDATE fmla2           
	SET CustomerNumber = '330951652'
		FROM DataIOTCSFMLA2 fmla2          
		WHERE fmla2.mapClientID = @intClientID          
			AND fmla2.mapJobID = @intJobID          
			AND fmla2.mapDirectionFlag = 0
	EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg          
	
	SET @varLogMsg = 'Update Trailer'
	UPDATE Trailer           
	SET CustomerNumber = '330951652'
		FROM DataIOTCSTrailer Trailer          
		WHERE Trailer.mapClientID = @intClientID          
			AND Trailer.mapJobID = @intJobID          
			AND Trailer.mapDirectionFlag = 0

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg          

	/******************************************************************                                                                        
	  Add Record 8 information to output                                                                    
	*******************************************************************/    

	SET @varLogMsg = 'Add record 8 information'

	INSERT INTO [dbo].[DataIOTCSRecord8]
		(mapDataChangeDate,
		mapJobID,
		mapJobRunLogID,
		mapDirectionFlag,
		mapSystemID,
		mapClientID,
		mapRecordType,
		mapActionCode,
		mapErrorCode,
		CustomerNumber,
		EmployeeID,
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
		Field12)
	SELECT GetDate()				-- [mapDataChangeDate]
		,R8.mapJobID
		,R8.mapJobRunLogID
		,0					--[mapDirectionFlag]
		,R8.mapSystemID
		,R8.mapClientID
		,R8.mapRecordType
		,R8.mapActionCode
		,R8.mapErrorCode
		,'330951652'
		,R8.Field3
		,R8.Field1
		,'330951652'
		,R8.Field3
		,R8.Field4
		,R8.Field5
		,R8.Field6
		,R8.Field7
		,R8.Field8
		,R8.Field9
		,R8.Field10
		,R8.Field11
		,R8.Field12
	  FROM DataIOTCSRecord8 R8
	  WHERE	R8.mapJobID			= @intJobID
		AND	R8.mapDirectionFlag	= 1	
		AND 	R8.Field3 IN (SELECT EmployeeID FROM #tmpBHE)
	
	/******************************************************************                                                                        
	  Update Trailer Counts                                                                        
	*******************************************************************/    
/*
	SET @varLogMsg = 'Update Trailer - Error Top Trailer'
	UPDATE TOP (1) Trailer  
		Set mapErrorCode = 99  
		FROM DataIOTCSTrailer Trailer  
	 	WHERE Trailer.mapClientID = @intClientID
	 		AND Trailer.mapJobID = @intJobID  
	  		AND Trailer.mapDirectionFlag = 0  
*/	  	 	                                                                        
	EXEC sp_TCS_DataIO_Update_TrailerCounts @intClientID, @intJobID, @intJobRunLogID                                                
	                                                 
	SET @varLogMsg = 'Update Trailer - Counts Update'
	EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg      
	
	Drop table #tmpBHE

	End Try
		
	Begin Catch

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
