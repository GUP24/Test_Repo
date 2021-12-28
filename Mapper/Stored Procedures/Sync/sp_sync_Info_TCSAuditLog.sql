CREATE PROCEDURE [dbo].[sp_sync_Info_TCSAuditLog]                        
                          
                        
                        
AS                        
                        
                        
/******************************************************************                        
                      
                        
Inputs  :     JobID                        
                          
Returns :   None                        
                        
Authors : Gaye Finn  10/02/2012                      
                        
                       
EXEC   sp_sync_Info_TCSAuditLog                      
                        
                        
                        
*******************************************************************/                        
                        
DECLARE @intError  int                        
DECLARE @varMessage  varchar(255)                        
DECLARE @varSPName  varchar(50)                        
                        
                        
                        
SELECT                       
  [mapAuditLogID]                      
       ,[TCSCustomerNumber]                      
      ,[TCSCustomerName]                      
      ,[ExtractDate]                            
      ,PreEditStartTime=CAST([PreEditStartTime] AS VARCHAR(20))                    
      ,PreEditEndTime=CAST([PreEditEndTime] AS VARCHAR(20))                    
      ,[PreEditComplete]                      
      ,PreEditResult=                     
   CASE WHEN PreEditResult ='0' THEN 'Pending' WHEN PreEditResult ='1' THEN 'Success' WHEN PreEditResult ='2' THEN 'Failed' END             
   ,PreEditReport =             
   CASE WHEN PreEditErrors ='1' THEN [PreEditReport] END             
      ,[LoadStartTime]                      
      ,[LoadEndTime]                      
      ,[LoadComplete]                      
                
   , LoadResult =             
      CASE WHEN PreEditComplete = '1' AND PreEditResult = '1'             
      THEN             
  CASE WHEN LoadResult= '0' THEN 'Pending' WHEN LoadResult = '1' THEN 'Success'            
  ELSE null            
  END           
              
  ELSE           
  null            
  END            
              
                      
      , [ArchiveFileName] AS 'SourceFile'             
                  
                           
            
    FROM [mapTCSAuditLog] AL1          
    WHERE AL1.[mapAuditLogID] IN (          
    SELECT TOP 5 mapAuditLogID          
    FROM [mapTCSAuditLog] AL2          
    WHERE ISNULL(AL1.[TCSCustomerNumber],'') = ISNULL(AL2.[TCSCustomerNumber],'')      
    ORDER BY AL2.[mapAuditLogID] DESC        
    )          
    ORDER BY [mapAuditLogID] DESC         
          
         
              
          
             
             
          
            
                        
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
   WHEN 1 THEN 'Error There was a Problem Truncating the BAFF Tables'                        
   WHEN 2 THEN 'Error There was a Problem Deleting the specified Employer in the BAFF Tables'                        
   END                        
                        
 --This will Raise the Error with the SP Name :: Error Message Set Above                        
 SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')                        
 RAISERROR(@varMessage, 16, 1)                        
                        
 RETURN 

go
dba.stagetodbo
go
