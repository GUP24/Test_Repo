create procedure stage.sp_BATL_JobLogic_Standard      
        (        
          @intClientID  as int,         
          @intJobID   as int,        
          @intSystemID  as int,      
          @intJobRunLogID  as int,        
          @intTestMode  as int,        
          @intAuditMode  as int,        
          @intTrackChanges as int,    
    @intDirectionFlag   int     
        )        
      
      
AS      
      
      
/******************************************************************      
Purpose : This Proc will run standard job logic for a BATL job      
      
Inputs  :   mapClientID      
   mapJobID      
   LoadLogID      
   TestMode      
   AuditMode      
   TrackChanges      
   DirectionFlag    
        
Returns :   None      
      
Authors : Bobby Viall   09/27/2010         
      
History : Jeremy Gannaway  11/05/2010      
    -Added a call to Dynamic Mapping      
   Gaye Finn   12/08/2010      
    -Added Call to Reg Keys and also error out old coverages where there are duplicates      
   Gaye Finn   01/05/2011      
    -include Enroll Id when erroring out duplicate coverages      
   Gaye Finn   02/25/2011      
    -Added new mapDirectionFlag     
   Gaye Finn   03/02/2011      
    -Added Call to new Reg Keys    
   Bobby Viall 09/08/2011     
    -Moved Registry Key logic to sp_BATL_CoreLogic    
Notes:        
      
*******************************************************************/      
      
DECLARE @intError   int      
DECLARE @varMessage   varchar(2000)      
DECLARE @varSPName   varchar(100)      
DECLARE @varLogMsg   varchar(255)      
      
DECLARE @vcRegValue   varchar(255)      
DECLARE @intJobTypeID  int      
DECLARE @varParamList  varchar(200)      
      
/*      
 DECLARE @intClientID  int      
 DECLARE @intJobID   int      
 DECLARE @intJobRunLogID  int      
 DECLARE @intTestMode  int      
 DECLARE @intAuditMode  int      
 DECLARE @intTrackChanges int      
      
 SET  @intClientID  = xx      
 SET  @intJobID    = xxx      
 SET  @intJobRunLogID  = -1      
 SET  @intTestMode   = 1      
 SET  @intAuditMode  = 0      
 SET  @intTrackChanges = 0      
*/      
      
      
SET NOCOUNT ON      
      
SET @varSPName = 'sp_BATL_JobLogic_Standard'     
    
    
/*************************************************************************      
 Dynamic Mapping      
*************************************************************************/      
SET @varLogMsg = 'Dynamic Mapping'      
      
EXEC sp_br_DataIO_DynamicMapping @intClientID,      
         @intJobID,      
         @intSystemID,      
         @intJobRunLogID,      
         1      
      
IF @@ERROR != 0       
 BEGIN      
  SET  @intError = 1      
  GOTO  ERRORHANDLER      
 END      
      
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg              
      
/*************************************************************************      
 CONVERSION      
*************************************************************************/      
SET @varLogMsg = 'Conversions'      
      
EXEC sp_Conversion_ForJobTables @intClientID,       
        @intJobID      
      
      
IF @@ERROR != 0       
 BEGIN      
  SET  @intError = 1      
  GOTO  ERRORHANDLER      
 END      
      
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg      
      
      
      
RETURN      
      
      
ERRORHANDLER:      
 --Get the SP Name      
SELECT @varSPName = OBJECT_NAME(@@PROCID)


      
 -- Store the Error Message in the var      
 SELECT @varMessage =       
  CASE @intError      
   WHEN 1 THEN 'Error at ' + @varLogMsg      
   ELSE 'General Error at #' + Cast(@intError as varchar)      
  END      
    
 --This will Raise the Error with the SP Name :: Error Message Set Above      
 SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')      
       
 /*************************************************************************      
  Log Error and Conclude Job Logging to mapDataProcessorMonitor      
 *************************************************************************/      
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0      
       
       
 RAISERROR(@varMessage, 16, 1)      
      
 RETURN 

go
dba.stagetodbo
go
