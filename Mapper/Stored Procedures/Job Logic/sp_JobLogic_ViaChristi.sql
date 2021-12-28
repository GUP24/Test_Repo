CREATE PROCEDURE [dbo].[sp_JobLogic_ViaChristi]  
       (    
        @intClientID  as int,     
        @intJobID    as int,    
        @intSystemID as int,  
        @intJobRunLogID  as int,    
        @intTestMode  as int,    
        @intAuditMode  as int,    
        @intTrackChanges  as int  
        )    
    
    
AS    
    
/******************************************************************    
Purpose : This Proc will perform the custom logic for Aramark.    
            This includes creating the trailer record and   
            creating the effective date.  
    
Table(s): DataIOGeneric    
         
Inputs  :   mapClientID    
      mapJobID    
      
Returns :   None    
    
Authors : Ben Knox  08/16/2011    
    
History:      
  
Notes:  
*******************************************************************/    
    
DECLARE @intError      int    
DECLARE @varMessage   varchar(2000)    
DECLARE @varSPName   varchar(100)    
DECLARE @varLogMsg   varchar(255)  
DECLARE @varDWGroupID  varchar(20)  
DECLARE @varDate           varchar(255)  
DECLARE @intDayofWeek    int  
DECLARE @varMonth     varchar(2)  
DECLARE @varDay      varchar(2)  
DECLARE @varYear     varchar(4)  
DECLARE @dtCurrentDate    datetime  
  
     
  
/******************************************************************    
   Create Effective Date  
*******************************************************************/    
    
SET @varLogMsg = 'Creating Effective Date'   
  
SET @dtCurrentDate = DATEADD(day, datepart(weekday, getdate()) * -1, getdate())  
  
IF(datepart(month, @dtCurrentDate) <= 9)  
BEGIN  
 SET @varMonth = '0' + cast(datepart(month, @dtCurrentDate) as varchar(1))  
END  
ELSE  
BEGIN  
 SET @varMonth = cast(datepart(month, @dtCurrentDate) as varchar(2))  
END  
  
IF(datepart(day, @dtCurrentDate) <= 9)  
BEGIN  
 SET @varDay = '0' + cast(datepart(day, @dtCurrentDate) as varchar(1))  
END  
ELSE  
BEGIN  
 SET @varDay = cast(datepart(day, @dtCurrentDate) as varchar(2))  
END  
  
SET @varYear = cast(datepart(year, @dtCurrentDate) as varchar(4))  
  
SET @varDate = @varYear + @varMonth + @varDay  
  
UPDATE DataIOGeneric SET Field6=@varDate  
     WHERE mapJobID=@intJobID  
     AND mapJobRunLogID= @intJobRunLogID  
  
  
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg   
    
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
