CREATE PROCEDURE stage.sp_dp_ClearMapperTables  
        (  
       		@intPrintSQLOnly   as int = 0  
        )  
  
  
AS  
  
  
/******************************************************************  
Purpose : This Proc will clear all data from the Mapper camTables, xxxCampus Tables in preparation for running a new job in Mapper
  
Inputs  :  	intPrintSQLOnly - Debug Print             
    
Returns :   None  
  
Authors : 	Richard W Collins  02/23/2006  
  
History:   
  
Notes:    
  
Sample:  
DECLARE 	@intJobsID		int
SET			@intJobsID	= xxx
  
exec sp_dp_ClearMapperTables @intJobsID
*******************************************************************/  
  
DECLARE @intError     int  
DECLARE @varMessage     varchar(255)  
DECLARE @varSPName     varchar(50)  
DECLARE @intRecordCount    int  
DECLARE @intRecordPosition   int  
DECLARE @vcTableName    varchar(400)  
DECLARE @nvcFieldList    nvarchar(2000)  
DECLARE @nvcFieldValues    nvarchar(2000)  
  
DECLARE @nvcTableName    nvarchar(200)  
DECLARE @nvcSQL      nvarchar(2000)  
  
 
DECLARE @tblTablesToClear table (  
          TableName    varchar(100),  
          ProcessOrder  int identity (1,1)  
         )  
  
/*  
   
 DECLARE @intJobsID     	int  
 DECLARE @intPrintSQLOnly   int  
   
 SET  	@intJobsID      	= xxx  
 SET  	@intPrintSQLOnly   	= 1  
  
*/  
  
SET NOCOUNT ON  
  
/******************************************************  
  
 Load table variable with Table names to clear
    
******************************************************/  
  
INSERT INTO @tblTablesToClear (TableName)  
SELECT Distinct DestTableName 
FROM    mapDataMover mdm
WHERE mdm.[Active]   =  1
  
IF @@ERROR != 0   
 	BEGIN  
  		SET @intError = 1
  		GOTO ERRORHANDLER  
 	END  
  
/******************************************************  
 Set up record count (total records) and record position (current record)  
******************************************************/  
  
SET  @intRecordPosition = 1  
  
SELECT 	@intRecordCount = Count(*)  
FROM 	mapDataMover
WHERE	Active = 1
  
IF @@ERROR != 0   
 	BEGIN  
  		SET @intError = 2
  		GOTO ERRORHANDLER  
 	END  
/******************************************************  
  
 Loop through all DataOut834 Tables  
 and set the AdditionalInformation field   
   
******************************************************/  
  
WHILE (@intRecordPosition <= @intRecordCount)  
	BEGIN  
    
  		SELECT @vcTableName = TableName  
  		FROM @tblTablesToClear  
  		WHERE ProcessOrder = @intRecordPosition  
    
    
  		-- Convert all varchar to nvarchar  
    	SET @nvcTableName = Cast(@vcTableName as nvarchar(2000))  
  
    
		-- Set SQL
  		SET @nvcSQL = N' DELETE FROM ' + @nvcTableName
        
         
		If (@intPrintSQLOnly = 1)  
   			PRINT (@nvcSQL)  
  		ELSE   
   			EXEC sp_executesql @nvcSQL  
  
	  	IF @@ERROR != 0   
	  	BEGIN  
	   		SET @intError = 3  
	   		GOTO ERRORHANDLER  
	  	END  
   
  		-- Increment Record Position  
  		SET @intRecordPosition = @intRecordPosition + 1  
 	END  
  
  
   
RETURN  
  
  
ERRORHANDLER:  
	 --Get the SP Name  
SELECT @varSPName = OBJECT_NAME(@@PROCID)


	  
	 -- Store the Error Message in the var  
	 SELECT @varMessage =   
	  CASE @intError  
	   WHEN 1 THEN 'Error There was a Problem Populating the temp table for clearing data from Mapper'  
	   WHEN 2 THEN 'Error There was a Problem Determining the # of tables to delete'
	   WHEN 3 THEN 'Error There was a Problem Executing the dynamic SQL for deleting Tables'  
	  END  
	  
	 --This will Raise the Error with the SP Name :: Error Message Set Above  
	SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')  
	RAISERROR(@varMessage, 16, 1)  
  
RETURN  

go
dba.stagetodbo
go
