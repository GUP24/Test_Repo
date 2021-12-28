CREATE PROCEDURE [dbo].[sp_Move_Job_Data_Config_To_NISD_P01_carTable]   
       (      
        @intClientID int,    
        @intJobID int        
       )      
        
AS      
      
      
/******************************************************************      
Purpose : This Proc will copy data from mapJobDataConfig table to new unified car tables.    
          
          The tables for all 3 jobs were in different car tables and are now in the following:
          
          carNISD_DeductionMappingAll
          carNISD_PayrollSuppLife
      
Inputs  :  mapClientID      
           mapJobID      
   
        
        
Returns : None      
      
Authors : Richard W. Collins     7/12/2016
      
History:       
      
Notes:      
      
*******************************************************************/      

BEGIN
  
DECLARE @intError   int  
DECLARE @varMessage   varchar(2000)      
DECLARE @varSPName   varchar(100)      
DECLARE @varLogMsg   varchar(255)      
      
DECLARE @intJobRunLogID  int      
DECLARE @vcRegValue   varchar(255)  
DECLARE @carTableName varchar(255)  
DECLARE @intMapJobDataConfigDetailID int   
DECLARE @genericConfig bit
DECLARE @sqlCommand varchar (500)    
  
SET  @varSPName = 'sp_Move_Job_Data_Config'

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR      

/****************************************************************************    
// The following reads data from job registry  
*****************************************************************************/     
  
EXEC sp_mapGetDBRegValue @intClientID,       
       @intJobID,       
       'CurrentJobRunLogID',      
       @vcRegValue OUTPUT      
             
SET  @intJobRunLogID = @vcRegValue      
    
    
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR      
    
IF @@ERROR != 0       
 BEGIN      
  SET @intError = 1      
  GOTO ERRORHANDLER      
 END   
  
  
  
/****************************************************************************    
// The following section imports the config details into the temp table     
// specific to job id  
*****************************************************************************/       

/*

SET  @varLogMsg = 'Importing mapJobDataConfigDetail data into tempTable'  
  
SELECT mapJobID, mapJobDataConfigDetailID, DisplayName, GenericConfiguration  
 INTO #tmpcarTable   
 FROM mapJobDataConfigDetail   
 WHERE mapJobID = @intJobID  
   
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR   
  
IF @@ERROR != 0       
 BEGIN      
  SET @intError = 1      
  GOTO ERRORHANDLER      
 END   
   */
/****************************************************************************    
// The following section loops through the temp table, selects the top row and empties the   
// associated car table, populates the car table with the dataconfig data and then deletes the top row of the temp table when completed.  
*****************************************************************************/    
  /*
SET  @varLogMsg = 'Looping through temp table and creating the car table'  
  
WHILE (Select Count(*) From #tmpcarTable) > 0  
 BEGIN    
  SET @carTableName = 'car' + (SELECT TOP 1 DisplayName FROM #tmpcarTable)  
  SET @intMapJobDataConfigDetailID = (SELECT TOP 1 mapJobDataConfigDetailID FROM #tmpcarTable)  
  SET @genericConfig = (SELECT TOP 1 GenericConfiguration FROM #tmpcarTable)  
-- delete car table    

  
  SELECT @sqlCommand = 'DROP TABLE ' + @carTableName  
  from mapJobDataConfigDetail  
  where mapJobDataConfigDetailID = @intMapJobDataConfigDetailID  
  
  EXEC (@sqlCommand)  
  
  SELECT @sqlCommand = 'CREATE TABLE dbo.' + @carTableName + '(  
   mapJobID int,   
   '+ case when Field1 is not null then Field1 else 'Field1' end + ' varchar(255),'  
   + case when Field2 is not null then Field2 else 'Field2' end + ' varchar(255),'  
   + case when Field3 is not null then Field3 else 'Field3' end + ' varchar(255),'  
   + case when Field4 is not null then Field4 else 'Field4' end + ' varchar(255),'  
   + case when Field5 is not null then Field5 else 'Field5' end + ' varchar(255),'  
   + case when Field6 is not null then Field6 else 'Field6' end + ' varchar(255),'  
   + case when Field7 is not null then Field7 else 'Field7' end + ' varchar(255),'  
   + case when Field8 is not null then Field8 else 'Field8' end + ' varchar(255),'  
   + case when Field9 is not null then Field9 else 'Field9' end + ' varchar(255),'  
   + case when Field10 is not null then Field10 else 'Field10' end + ' varchar(255)'   
    + ')'   
  from mapJobDataConfigDetail  
  where mapJobDataConfigDetailID = @intMapJobDataConfigDetailID  
    
  --PRINT (@sqlCommand)  
  
  EXEC (@sqlCommand)  
    
  
-- populate car table with job data config detail table
	PRINT ( @genericConfig )  
  IF (@genericConfig = 1)    
   BEGIN  
    SET  @varLogMsg = 'Copy from Data Config table To car table'      
      
     SET @sqlCommand = ('INSERT INTO ' + @carTableName +    
    ' SELECT     
      [mapJobID]    
     ,[Field1]    
     ,[Field2]    
     ,[Field3]    
     ,[Field4]    
     ,[Field5]  
     ,[Field6]    
     ,[Field7]    
     ,[Field8]    
     ,[Field9]    
     ,[Field10]    
    from mapJobDataConfig    
    WHERE mapJobDataConfigDetailID = ' + CAST (@intMapJobDataConfigDetailID AS varchar) + '    
     AND ActiveConfiguration = 1    
     AND mapJobID = ' + CAST (@intJobID AS varchar))  
     
     PRINT ( @sqlCommand )
     EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @carTableName, 1, -1, @@ERROR   
     EXEC( @sqlCommand )
     SET @varLogMsg = @varLogMsg + ' ' + CAST (@@ROWCOUNT AS varchar)
     PRINT ( 'Done @sqlCommand' ) 
      
       
          
        
    EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR      
          
    IF @@ERROR != 0       
     BEGIN      
      SET @intError = 1      
      GOTO ERRORHANDLER      
     END            
          
    RETURN      
   END       
  DELETE TOP (1) FROM #tmpcarTable  
 END   
    
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR      
      
IF @@ERROR != 0       
 BEGIN      
  SET @intError = 1      
  GOTO ERRORHANDLER      
 END   
   
    
  
  */
RETURN  
  
END
      
ERRORHANDLER:      
 --Get the SP Name      
SELECT @varSPName = OBJECT_NAME(@@PROCID)


      
 -- Store the Error Message in the var      
 SELECT @varMessage =       
  CASE @intError      
   WHEN 1 THEN 'TBC '      
   WHEN 2 THEN 'TBC '      
     
  END      
      
 --This will Raise the Error with the SP Name :: Error Message Set Above      
 SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')      
 RAISERROR(@varMessage, 16, 1)      
      
 RETURN  

go
dba.stagetodbo
go
