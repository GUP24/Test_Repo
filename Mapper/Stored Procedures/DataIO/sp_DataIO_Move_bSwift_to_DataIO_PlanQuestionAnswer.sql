create procedure [dbo].[sp_DataIO_Move_bSwift_to_DataIO_PlanQuestionAnswer]    
       (    
        @intClientID  int,    
        @intJobID    int,    
        @mapFileLoadLogID  int  
       )    
    
    
AS    
    
    
/******************************************************************    
Purpose : This Proc will populate the Plan Question Answer DataIO table(s).    
   Table(s): DataIOMemberPlanQuestionAnswer  
    
Inputs  :     
 mapClientID    
 mapJobID      
 mapFileLoadLogID   
   
      
Returns :   None    
    
Authors : Ray Shannon   April, 11th, 2017      
    
  
    
Notes :    
    
*******************************************************************/    
    
DECLARE @intError   int    
DECLARE @varMessage   varchar(2000)    
DECLARE @varSPName   varchar(100)    
DECLARE @varLogMsg   varchar(255)   
  
DECLARE @intJobRunLogID  int    
DECLARE @vcRegValue   varchar(255)     
  
SET  @varSPName = 'sp_DataIO_Move_bSwift_to_DataIO_PlanQuestionAnswer'      
SET  @varLogMsg = 'Move XML data into the DataIO_PlanQuestionAnswer table '    
  
/*************************************  
***** This returns the @intJobRunLogID   
*****  from the registry value  
*************************************/  
    
EXEC sp_mapGetDBRegValue @intClientID,     
       @intJobID,     
       'CurrentJobRunLogID',    
       @vcRegValue OUTPUT    
           
SET  @intJobRunLogID = @vcRegValue    
  
  
/***************************************************************  
***** This section populates DataIOMemberPlanQuestionAnswer   
***** from the bSwiftMemberPlanQuestionAnswer table  
***************************************************************/  
  
  
insert into DataIOMemberPlanQuestionAnswer  
([mapClientID],  
 [mapJobID] ,  
 [mapFileLoadLogID],   
 [UserQuestionID] ,  
 [UserID],  
 [PlanID],  
 [PlanQuestionID],  
 [Question],  
 [Answer],  
 [SavedDateTime],  
 [dateImported])  
SELECT    
 mapClientID  
 ,@intJobID   
 ,@mapFileLoadLogID   
 ,UserQuestionID   
 ,UserID   
 ,PlanID   
 ,PlanQuestionID   
 ,Question   
 ,Answer  
 ,SavedDateTime  
 ,dateImported  
FROM bSwiftMemberPlanQuestionAnswer PlanQA    
WHERE PlanQA.mapClientID    = @intClientID    
 --AND CAST(IsNull(PlanQA.removedDate,'12/31/9999') as datetime) >= CAST('12/31/9999' as datetime)     
    
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR    
    
IF @@ERROR != 0     
 BEGIN    
  SET @intError = 1    
  GOTO ERRORHANDLER    
 END    
      
RETURN    
    
    
ERRORHANDLER:    
 --Get the SP Name    
SELECT @varSPName = OBJECT_NAME(@@PROCID)


    
 -- Store the Error Message in the var    
 SELECT @varMessage =     
  CASE @intError    
   WHEN 1 THEN 'Error - There was a problem inserting DataIOMemberPlanQuestionAnswer records. '     
  END    
    
 --This will Raise the Error with the SP Name :: Error Message Set Above    
 SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')    
 RAISERROR(@varMessage, 16, 1)    
    
 RETURN   

go
dba.stagetodbo
go
