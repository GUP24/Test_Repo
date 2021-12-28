CREATE PROCEDURE stage.sp_TrackChanges_834_DataIO_RemoveOrphanedDependents      
      (      
      @intClientID as int,      
      @intJobID as int      
      )      
      
      
AS      
      
      
/******************************************************************      
Purpose : This procedure will remove any Dependent records that are on a file without their subscriber.      
   (Surviving insureds should be moved to the Subscriber position by setting INS01 to 'Y'; this      
   code will not affect those records.)      
      
Inputs  :   ClientID      
   JobID      
        
Returns :   None      
      
Authors : Bobby Viall   10/19/2010      
      
History :       
 G Finn (  
  Remove first SQL Update Query where because there may be more than one INS Subscriber record due to multiple planid's qc#144293)    
     Changed second Update Query to check for IncludeInFile=1 for Subscriber Record  
Notes :      
      
*******************************************************************/      
      
SET NOCOUNT ON      
      
DECLARE @intError  int      
DECLARE @varMessage  varchar(255)      
DECLARE @varSPName  varchar(50)      
      
DECLARE @varStoredProc varchar(200)      
DECLARE @varLogMsg  varchar(500)      
      
      
---- Exclude Dependent records where Subscriber's record is in the DataIO table but IncludeInFile != 1      
--SET @varLogMsg = 'Exclude Dependent records where Subscribers record is in the DataIO table but IncludeInFile != 1'      
      
--UPDATE  INS_Dep      
--SET  IncludeInFile      = 86      
--FROM  DataIO834INS INS_Sub      
--INNER JOIN  DataIO834INS INS_Dep      
-- ON  INS_Sub.mapJobID     = INS_Dep.mapJobID      
-- AND INS_Sub.mapDirectionFlag   = INS_Dep.mapDirectionFlag       
-- AND INS_Sub.SubscriberID    = INS_Dep.SubscriberID      
-- AND INS_Sub.IsSubscriber    = 1      
-- AND INS_Dep.IsSubscriber    = 0      
--WHERE  INS_Sub.mapJobID     = @intJobID      
-- AND INS_Sub.mapDirectionFlag   = 0      
-- AND INS_Sub.IncludeInFile    != 1      
-- AND INS_Dep.IncludeInFile    = 1      
-- AND INS_Dep.INS01_Yes_No_Cond_Resp_Code = 'N'      
      
--IF @@ERROR != 0       
-- BEGIN      
--  SET @intError = 1      
--  GOTO ERRORHANDLER      
-- END      
      
      
-- Exclude Dependent records where Subscriber's record is NOT in the DataIO table at all      
SET @varLogMsg = 'Exclude Dependent records where Subscribers record is NOT in the DataIO table at all'      
      
UPDATE  INS_Dep      
SET  IncludeInFile      = 86      
FROM  DataIO834INS INS_Dep       
LEFT OUTER JOIN DataIO834INS INS_Sub      
 ON  INS_Sub.mapJobID     = INS_Dep.mapJobID      
 AND INS_Sub.mapDirectionFlag   = INS_Dep.mapDirectionFlag       
 AND INS_Sub.SubscriberID    = INS_Dep.SubscriberID      
 AND INS_Sub.IsSubscriber    = 1      
 AND INS_Dep.IsSubscriber    = 0     
 AND INS_Sub.IncludeInFile    = 1      
WHERE  INS_Dep.mapJobID     = @intJobID      
 AND INS_Dep.mapDirectionFlag   = 0      
 AND INS_Dep.IncludeInFile    = 1      
 AND INS_Dep.INS01_Yes_No_Cond_Resp_Code = 'N'      
 AND INS_Sub.MemberID     IS NULL      
      
IF @@ERROR != 0       
 BEGIN      
  SET @intError = 1      
  GOTO ERRORHANDLER      
 END      
      
      
-- Propogate changes to all other record types      
SET @varLogMsg = 'Propogate changes to all other record types'      
      
EXEC sp_834_DataIO_ChangeIncludeInFileFlag  @intClientID,      
            @intJobID,      
            'DataIO834INS',      
            86      
      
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
   END      
      
 --This will Raise the Error with the SP Name :: Error Message Set Above      
 SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')      
 RAISERROR(@varMessage, 16, 1)      
      
 RETURN 

go
dba.stagetodbo
go
