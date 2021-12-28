CREATE PROCEDURE stage.sp_TCS_JobLogic_Seaboard_T01                  
       (@intClientID    as int,                     
  @intJobID      as int,                  
  @intSystemID  as int,                  
  @intJobRunLogID  as int,                  
  @intTestMode    as int,                    
  @intAuditMode    as int,                    
  @intTrackChanges as int                    
       )                    
                    
AS                    
                                                                                                                                     
/******************************************************************                    
Purpose : Perform custom job logic for the Seaboard T01                  
                    
Inputs  : 	DataIOTCSHeader
		DataIOTCSDemo
		DataIOTCSCoverage
		DataIOTCSTrailer
		carSeaboardTCSMapping, 
		DataIOGeneric (containing Seaboard raw file)
                  
Returns :   None                    
                   
Authors : Jay Buckley 09/12/2014   QC#196295
                    
History:                    
                   
Notes:    This SP fills in the Policy, PEG and Choice from a CAR table
	  when a matching value is found from the input file provided
	  by Seaboard to the CAR table. If no match is found the 
	  default is used.
	  
	  It also fills in the record counts on the trailer record.
                   
*******************************************************************/                    
                  
/*                  
 DECLARE @intClientID  int                  
 DECLARE @intJobID   int                  
 DECLARE @intSystemID  int                  
 DECLARE @intJobRunLogID  int                  
 DECLARE @intTestMode  int                  
 DECLARE @intAuditMode  int                  
 DECLARE @intTrackChanges int                  
                  
 SET  @intClientID  = 22034                
 SET  @intJobID    = 2992                
 SET  @intSystemID  = 1                  
 SET  @intJobRunLogID  = -1                  
 SET  @intTestMode   = 1                  
 SET  @intAuditMode  = 0                  
 SET  @intTrackChanges = 0                  
                   
 EXEC sp_TCS_JobLogic_Seaboard_T01 @intClientID,                  
         @intJobID,                  
         @intSystemID,                  
         @intJobRunLogID,                  
         @intTestMode,                  
         @intAuditMode,                  
         @intTrackChanges                  
*/                  
                  
                    
DECLARE @intError   int                    
DECLARE @varMessage   varchar(2000)                    
DECLARE @varSPName   varchar(100)                    
DECLARE @varLogMsg   varchar(255)                  
                  
DECLARE @vcRegValue   varchar(255)                  
                  
SET  @varSPName = 'sp_TCS_JobLogic_Seaboard_T01'                   
                  

/******************************************************************                    
  Update Product, Policy, PEG and Choice using values from car
 *******************************************************************/   

SET @varLogMsg = 'Update Coverage Records'                     

/* Match found */                 
UPDATE C
SET C.Product = car.Product,
	C.Policy = car.Policy,
	C.PolicyEligibilityGroupClass = car.PolicyEligGrp,
	C.Choice = car.Choice
	
FROM DataIOTCSCoverage C
	Inner Join DataIOGeneric gen
	 	on (gen.mapJobID = @intJobID            
	 		AND C.EmployeeID = gen.Field2)
	Inner Join carSeaboardTCSMapping car
	 	on (car.PlanNumber = gen.Field4)
	
WHERE C.mapJobID = @intJobID            
 AND C.mapDirectionFlag = 0

/* Use Deafult */ 
UPDATE C
SET C.Product = car.Product,
	C.Policy = car.Policy,
	C.PolicyEligibilityGroupClass = car.PolicyEligGrp,
	C.Division = car.Division,
	C.Choice = car.Choice
	
FROM DataIOTCSCoverage C
	Inner Join DataIOGeneric gen
	 	on (gen.mapJobID = @intJobID            
	 		AND C.EmployeeID = gen.Field2)
	Inner Join carSeaboardTCSMapping car
	 	on (gen.Field4 is NULL
	 		AND PlanNumber is NULL)
	
WHERE C.mapJobID = @intJobID            
 AND C.mapDirectionFlag = 0
 
                    
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                     
                    
IF @@ERROR != 0                       
 BEGIN                      
  SET @intError = 1                      
  GOTO ERRORHANDLER                      
 END                      

/******************************************************************                                                                      
  Update Trailer Counts                                                                      
*******************************************************************/                                                                       
SET @varLogMsg = 'Update Trailer Counts'                                                                       
                                                                      
EXEC sp_TCS_DataIO_Update_TrailerCounts @intClientID, @intJobID, @intJobRunLogID                                              
                                               
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg            
            
IF @@ERROR != 0                       
 BEGIN                      
  SET @intError = 1                      
  GOTO ERRORHANDLER                      
 END                                          
RETURN                                                                    
            
/******************************************************************                                                                      
  Error Handler                                                                      
*******************************************************************/                               
ERRORHANDLER:                    
  --Get the SP Name                  
SELECT @varSPName = OBJECT_NAME(@@PROCID)


           
 -- Store the Error Message in the var                  
 SELECT @varMessage =                   
  CASE @intError                  
   WHEN 1 THEN 'Error: There was a problem with ' + @varLogMsg + '.'                  
   ELSE 'General Error at ' + Cast(@intError as varchar)                  
  END                  
                  
 --This will Raise the Error with the SP Name :: Error Message Set Above                  
 SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')                  
                   
 /*************************************************************************                  
  Log Error and Conclude Job Logging to mapDataProcessorMonitor                  
 *************************************************************************/                  
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0, 0                
                   
 RAISERROR(@varMessage, 16, 1)                
                  
 RETURN

go
dba.stagetodbo
go
