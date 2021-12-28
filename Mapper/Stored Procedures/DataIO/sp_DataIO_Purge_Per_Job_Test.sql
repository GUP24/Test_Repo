CREATE PROCEDURE [STAGE].[sp_DataIO_Purge_Per_Job_Test]  
(  
 @intJobID int  
)  
  
AS  
  
/******************************************************************  
Purpose : This Proc will clear the DataIO tables per mapJobID.  
  
Inputs  :   JobID  
  
Returns :   None  
  
Authors : Bobby Viall   08/19/2010  
  
History : Jeremy Gannaway  11/08/2010  
    -Added DataIOTCS Tables  
    -Added DataIOGeneric Table  
   Jeremy Gannaway  12/20/2010  
    -Added DataIO Tables (bas)  
   Jeremy Gannaway  02/16/2010  
    -Added DataIOPolicyDivision  
   G Finn    02/24/2010  
    -Added DataIOGeneric_TCSClaimsandPayments  
   G Finn    03/03/2010  
    -Added DataIOGeneric_1,DataIOGeneric_2,DataIOGeneric_3,DataIOGeneric_4  
   Bobby Viall   03/14/2011  
    -Added DataIOESO  
   Bobby Viall   04/06/2011  
    -Added DataIOMemberCustomBenefit, DataIOMemberCustomDemographic, DataIOMemberCustomEmployment, DataIOMemberCustomHR  
   Bobby Viall   04/18/2011  
    -Added DataIOClientBusinessUnit, DataIOClientRegion  
   Bobby Viall   04/18/2011  
    -Replaced explicit DELETE statements with temp table and loop  
   Jeremy Gannaway  06/02/2011  
    -Added OR mapTableTypeID = 15 to the table selection query to  
     include tables that don't follow the DataIO naming convention  
     but still need to be purged for BATL jobs  
   Gaye Finn    12/11/2012  
    -Modified to limit locking errors (TRY/CATCH Blocks added). Added additional logging  
   Richard W Collins  2/12/2014  
   QC #189419  
    -Added logic to call sp_DataIO_Copy_dsDataIO_to_DataIO_All to move test datasets into DataIO tables  
     under the conditions that we are in a Mapper DEV or Acceptance environment AND there is a Job Registry  
     key UseTestDataSet = x where x is the mapDataSetID of the dataset to copy.  
   Jeremy Gannaway  03/05/2014  QC# 190434  
    -Added code to get tables from the fn_get_mapTablesToPurge function  
    -Formatted code  
      
Notes:  
-- EXEC DBA.StageToDBO  
*******************************************************************/  
  
	DECLARE @intError   int  
	DECLARE @varMessage   varchar(2000)  
	DECLARE @varSPName   varchar(100)  
	DECLARE @varLogMsg   varchar(255)  
	  
	DECLARE @varSQL     varchar(8000)  
	DECLARE @recordCount   int  
	DECLARE @recordPosition   int  
	DECLARE @varTableName   varchar(100)  
	DECLARE @Tries tinyint  
	  
	DECLARE @ErrorMessage VARCHAR(4000)  
	DECLARE @ErrorSeverity INT  
	DECLARE @ErrorState INT  
	DECLARE @bRetry BIT =1  
  
BEGIN TRY  
	SET @varSPName = 'sp_DataIO_Purge_Per_Job_Test'  
	
	-------------------------------------- 
	SET @varLogMsg = 'Begin: ' + @varSPName
	EXEC sp_dp_LogDataProcessorState @intJobID, -1, 0, @varSPName , @varLogMsg, 1, -1 
	-------------------------------------- 
					  
	/**************************************************************  
	 Get Tables To Purge  
	**************************************************************/  
	CREATE TABLE #tmpTables (recordPosition int identity(1,1), TableName varchar(100))  
	  
	INSERT INTO #tmpTables (TableName)  
	SELECT TableName  
	FROM fn_get_mapTablesToPurge(@intJobID)  
		  
	/**************************************************************  
	 Loop through all the tables and clear them at the mapJobId level  
	**************************************************************/  
	SELECT @recordCount = count(*), @recordPosition = 1 FROM #tmpTables  

	--------------------------------------                              
	-- Used to check if table has records                                                      
	Declare @sSQL NVARCHAR(max)    
	Declare @HasRecords Int     
	-------------------------------------- 
  

  
	WHILE (@recordPosition <= @recordCount)  
	BEGIN  
		SELECT @varTableName = TableName  
		FROM #tmpTables  
		WHERE recordPosition = @recordPosition  
  
		--------------------------------------                   
		-- Find out if table has records      
		Set @HasRecords = 0    
		SET @sSQL = 'Select @HasRecords = 1 Where Exists (Select mapJobId From ' + @varTableName + ' Where mapJobId = ' +Cast (@intJobID As VarChar) + ')'    
		EXEC sp_executesql    
		@sSQL,    
		N'@HasRecords Int Output',    
		@HasRecords Output    
		-------------------------------------- 
  
		--------------------------------------   
		IF @HasRecords = 1
		BEGIN
		--------------------------------------	
			SET @varLogMsg = 'Starting Purging for table:' + @varTableName  
			SET @varSQL = 'DELETE FROM ' + @varTableName + ' WHERE mapJobId = ' + CAST(@intJobID as varchar)  

			EXEC sp_dp_LogDataProcessorState @intJobID, -1, 0, @varSPName , @varLogMsg, 1, -1  
			  
			SET @Tries = 1  
			 
			WHILE (@bRetry =1)  
			BEGIN  
				BEGIN TRY  
					EXEC (@varSQL)  
					
					-------------------------------------- 
					SET @varLogMsg = 'Complete Purging for table:' + @varTableName + '(RowCount: ' + Cast(@@ROWCOUNT As VarChar) + ')' 
					EXEC sp_dp_LogDataProcessorState @intJobID, -1, 0, @varSPName , @varLogMsg, 1, -1 
					-------------------------------------- 
					
					BREAK  
				END TRY  
				
				BEGIN CATCH  
					SET @ErrorMessage = ERROR_MESSAGE()  
  
					--If this is a deadlock then try again - max retries 5 times  
					IF ( ERROR_NUMBER() = 1205 )  
					BEGIN  
						SET @Tries = @Tries + 1  
						IF (@Tries > 5) -- Check whether Retry Counter reached 5  
						BEGIN  
							SET @bRetry=0  
							RAISERROR(@ErrorMessage, 18, 1)  
						END  
						ELSE  
						BEGIN  
							SET @bRetry=1  
							WAITFOR DELAY '00:00:05'  
							CONTINUE  
						END  
					END  
					ELSE  
					BEGIN  
						SET @bRetry=0  
						RAISERROR(@ErrorMessage, 18, 1)  
					END  
				END CATCH;  
			END  
		END 
		SET @recordPosition = @recordPosition + 1   
		
	-------------------------------------- 	
	END  
	-------------------------------------- 
	
	DROP TABLE #tmpTables 
	/**************************************************************  
    QC #189419  
    Call copy from dsTables to dsDataIO tables for all test data sets  
    when the job is run from DEV or ACC Mapper    
	**************************************************************/  
  
	DECLARE @varKeyValue as varchar(255)  
	DECLARE @intClientID as int  
	DECLARE @intDataSetID as int  
  
	-- Retrieve the Mapper Environment Variable  
	EXEC sp_dp_GetDataProcessorRegistryKeyValue -1, 'DP_Environment', @varKeyValue OUTPUT  
  
	-- IF we are in DEV or ACC then allow mapDataSet Retrivial  
	IF(@varKeyValue = 'DEV' OR @varKeyValue = 'ACC')  
	BEGIN  
  
		SELECT @intClientID = mapEmployersID  
		FROM mapJobs  
		WHERE mapJobsID = @intJobID  
		  
		-- Determine if the mapDataSetID Job Registry Key is set  
		EXEC sp_mapGetDBRegValue @intClientID, @intJobID, 'mapDataSetID',@varKeyValue OUTPUT  
	         
		If (@varKeyValue Is Not Null and IsNumeric(@varKeyValue) = 1)  
		BEGIN  
			SET @intDataSetID = CAST(@varKeyValue as int)  
			EXEC sp_dsDataIO_Copy_From_DataIO_All @intClientID, @intJobID, @intDataSetID  
		END     
	END  
  
	-------------------------------------- 
	SET @varLogMsg = 'Complete: ' + @varSPName
	EXEC sp_dp_LogDataProcessorState @intJobID, -1, 0, @varSPName , @varLogMsg, 1, -1 
	-------------------------------------- 
	
END TRY  
BEGIN CATCH  
	  
	 --Get the SP Name  
SELECT @varSPName = OBJECT_NAME(@@PROCID)


	  
	 --This will Raise the Error with the SP Name :: Error Message Set Above  
	 SET @varMessage = @varSPName + ' :: ' + ISNULL(@ErrorMessage,'')  
	 RAISERROR(@varMessage, 16, 1)  
	   
END CATCH  

go
dba.stagetodbo
go
