CREATE PROCEDURE stage.sp_JobLogic_Standard_BenefitFocus_Outbound_iMax_EOI  
(  
 @intClientID  as int,  
 @intJobID   as int,  
 @intSystemID  as int,  
 @intJobRunLogID  as int,  
 @intTestMode  as int,  
 @intAuditMode  as int,  
 @intTrackChanges as int  
)  
  
AS  
  
/******************************************************************  
Purpose :   This Proc will run logic for the Benefit Focus EOI Outbound iMax XML Feed  
  
Inputs  :   ClientID  
     JobID  
     TestMode  
     AuditMode  
     TrackChanges  
  
Returns :   None  
  
Authors :   QC #201977  
            Richard W Collins    11/07/2015  
  
History :  
  
Notes :  
  
DECLARE @intClientID int  
DECLARE @intJobID int  
DECLARE @intJobRunLogID int  
DECLARE @intTestMode int  
DECLARE @intAuditMode int  
DECLARE @intTrackChanges int  
DECLARE @intSystemID int  
  
SET @intClientID = 30012  
SET @intJobID = 4230  
SET @intJobRunLogID = -1  
SET @intTestMode = 1  
SET @intAuditMode = 0  
SET @intTrackChanges = 0  
SEt @intSystemID = 3  
  
exec sp_JobLogic_Standard_BenefitFocus_Outbound_iMax_EOI @intClientID,  
        @intJobID,  
        @intSystemID,  
        @intJobRunLogID,  
        @intTestMode,  
        @intAuditMode,  
        @intTrackChanges  
  
*******************************************************************/  
  
DECLARE @intError  int  
DECLARE @varMessage  varchar(255)  
DECLARE @varSPName  varchar(50)  
  
DECLARE @varLogMsg  varchar(500)  
DECLARE @vcRegValue  varchar(255)  
  
DECLARE @variMaxFileVersion  varchar(10)                                  
DECLARE @variMaxReceiverID  varchar(20)                                  
DECLARE @variMaxSenderID  varchar(20)                                  
DECLARE @variMaxUNUMSenderID  varchar(20)   
DECLARE @variMaxUsageInd  varchar(20)    
  
SET @varSPName = object_name(@@procid)  
  
/***********************************************************************************************                                    
  
                  Get Registry Values iMax File Values                           
     
***********************************************************************************************/                       
  
  
  
/******************************************************************                                    
   iMax_FileVersion   
*******************************************************************/      
SET @varLogMsg = 'Get Registry Value - iMax_FileVersion = '                                  
                                  
EXEC sp_mapGetDBRegValue @intClientID,                                     
       @intJobID,                                     
       'iMax_FileVersion',                                    
       @vcRegValue OUTPUT                            
                                
SET @variMaxFileVersion = @vcRegValue     
  
SET @varLogMsg = @varLogMsg + @variMaxFileVersion      
  
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg     
  
  
/******************************************************************                                    
   iMax_ReceiverID             
*******************************************************************/      
SET @varLogMsg = 'Get Registry Value - iMax_ReceiverID = '      
   
EXEC sp_mapGetDBRegValue @intClientID,                                     
       @intJobID,                                     
     'iMax_ReceiverID',                                    
       @vcRegValue OUTPUT                                   
                                  
SET @variMaxReceiverID = @vcRegValue      
  
SET @varLogMsg = @varLogMsg + @variMaxReceiverID      
  
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg   
  
  
/******************************************************************    
   iMax_SenderID             
*******************************************************************/   
  
SET @varLogMsg = 'Get Registry Value - iMax_SenderID = '      
  
EXEC sp_mapGetDBRegValue @intClientID,               
 @intJobID,                                     
       'iMax_SenderID',                                    
       @vcRegValue OUTPUT            
         
SET @variMaxSenderID = @vcRegValue    
  
SET @varLogMsg = @varLogMsg + @variMaxSenderID      
  
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg   
  
  
/******************************************************************                                    
   iMax_UnumSenderID             
*******************************************************************/   
  
SET @varLogMsg = 'Get Registry Value - iMax_UnumSenderID = '      
  
EXEC sp_mapGetDBRegValue @intClientID,               
       @intJobID,                                     
       'iMax_UnumSenderID',                                    
       @vcRegValue OUTPUT            
         
SET @variMaxUNUMSenderID = @vcRegValue    
  
SET @varLogMsg = @varLogMsg + @variMaxUNUMSenderID      
  
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg   
  
  
/******************************************************************                                    
   iMax_UsageInd             
*******************************************************************/   
                                  
                                
SET @varLogMsg = 'Get Registry Value - iMax_UsageInd = '      
  
                                
EXEC sp_mapGetDBRegValue @intClientID,                     
       @intJobID,                                     
       'iMax_UsageInd',                                    
       @vcRegValue OUTPUT              
         
SET @variMaxUsageInd = @vcRegValue      
  
SET @varLogMsg = @varLogMsg + @variMaxUsageInd     
                                  
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg      
  
  
  
  
/******************************************************************  
    Set the DataIOiMaxMetaData Identifier values for iMax files  
*******************************************************************/  
  
SET @varLogMsg = 'Set the DataIOiMaxMetaData Identifier values for iMax files'    
  
UPDATE D  
SET FileVersion = @variMaxFileVersion,  
    SenderID    = @variMaxSenderID,  
    ReceiverID  = @variMaxReceiverID,  
    UsageInd    = @variMaxUsageInd  
FROM DataIOiMaxFileMetaData D  
WHERE D.mapJobID = @intJobID  
   
Set @varLogMsg    = @varLogMsg    + ' - ' + cast (@@RowCount As VarChar)
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg   
  
/******************************************************************  
  Set the DataIOiMaxSender Identifier values for iMax files  
*******************************************************************/  
  
SET @varLogMsg = 'Set the DataIOiMaxSender Identifier values for iMax files'    
  
UPDATE D  
SET SenderID    = @variMaxUNUMSenderID  
FROM DataIOiMaxSenderV2 D  
WHERE D.mapJobID = @intJobID  
   
Set @varLogMsg    = @varLogMsg    + ' - ' + cast (@@RowCount As VarChar)
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg     
  
  
/******************************************************************  
  Set the DataIOiMaxSponsor Identifier values for iMax files  
*******************************************************************/  
  
SET @varLogMsg = 'Set the DataIOiMaxSponsor Identifier values for iMax files'    
  
UPDATE D  
SET SenderID    = @variMaxUNUMSenderID  
FROM DataIOiMaxSponsorV2 D  
WHERE D.mapJobID = @intJobID  
   
Set @varLogMsg    = @varLogMsg    + ' - ' + cast (@@RowCount As VarChar)
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg    
  
/******************************************************************                                  
  Only include people with a benefit                                
*******************************************************************/                                  
SET @varLogMsg = 'Only include people with a benefit'                 
                                
UPDATE ME                                
SET mapErrorCode = null                                
FROM DataIOiMaxMemberV2 ME                                
INNER JOIN DataIOiMaxBenefitV2 BF          
ON ME.MemberId = BF.MemberId                                
AND ME.mapJobID = BF.mapJobID                                
WHERE ME.mapJobID = @intJobID       

Set @varLogMsg    = @varLogMsg    + ' - ' + cast (@@RowCount As VarChar)
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg    
                                
                                
SET @varLogMsg = 'Only include Contract having a Benefit'    

UPDATE CON                               
SET mapErrorCode = null                                
FROM DataIOiMaxContractV2 CON                      
INNER JOIN DataIOiMaxBenefitV2 BF                                
ON CON.SubscriberID = BF.MemberId                                
AND CON.mapJobID = BF.mapJobID                              
WHERE CON.mapJobID = @intJobID        

Set @varLogMsg    = @varLogMsg    + ' - ' + cast (@@RowCount As VarChar)
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg    


SET @varLogMsg = 'Only include Sponsor having a Contract'    


UPDATE SP                               
SET mapErrorCode = null                                
FROM DataIOiMaxSponsorV2 SP                      
INNER JOIN DataIOiMaxContractV2 CON                                
ON SP.SponsorId = CON.SponsorId
AND SP.mapJobID = CON.mapJobID                             
WHERE CON.mapJobID = @intJobID  
and con.mapErrorCode IS NULL

                                
Set @varLogMsg    = @varLogMsg    + ' - ' + cast (@@RowCount As VarChar)
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg       
  
/******************************************************************                                  
  Populate DataIOiMaxFileMetaData                                  
*******************************************************************/     
SET @varLogMsg = 'Update DataIOiMaxFileMetaData'             
  
UPDATE D  
SET  
  FileVersion = @variMaxFileVersion,  
  SponsorCount = (  
                  SELECT COUNT(*)   
                  FROM  DataIOiMaxSponsorV2  
                  WHERE mapJobID = @intJobID   
                  AND mapErrorCode IS NULL  
                  ),  
  ContractCount = (  
                   SELECT COUNT(*)   
                   FROM DataIOiMaxContractV2   
                   WHERE mapJobID = @intJobID  
                   AND mapErrorCode IS NULL   
                  ),  
  SenderID = @variMaxSenderID  
    
    
FROM DataIOiMaxFileMetaData D  
WHERE D.mapJobID = @intJobID      
  


Set @varLogMsg    = @varLogMsg    + ' - ' + cast (@@RowCount As VarChar)
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg   

 
/*************************************************************************      
 Limit ETS_EOIPRODUCTSTATUS to most recent record
*************************************************************************/      

SET @varLogMsg = 'Limit ETS_EOIPRODUCTSTATUS to most recent record'      

SELECT mapJobID, mapFileLoadLogID, StakeHolderId, MAX(FinalActionDate) as FAD into #tmpETSPS
FROM ETS_EOIPRODUCTSTATUS
WHERE mapjobid = @intJobID
AND StatusCode in ('A','C','D')
GROUP BY
  mapJobID, mapFileLoadLogID, StakeHolderId
ORDER BY StakeHolderId


SELECT e.* into #ETS_EOIPRODUCTSTATUS
FROM ETS_EOIPRODUCTSTATUS e
  INNER JOIN #tmpETSPS t
    on e.mapJobID = t.mapJobID
    and e.mapFileLoadLogID = t.mapFileLoadLogID
    and e.FinalActionDate = t.FAD
    and e.StakeHolderId = t.StakeHolderId
WHERE e.mapJobID = @intJobID
    
    
DELETE
FROM ETS_EOIPRODUCTSTATUS
WHERE mapJobID = @intJobID


INSERT INTO ETS_EOIPRODUCTSTATUS
SELECT *
FROM #ETS_EOIPRODUCTSTATUS


Set @varLogMsg    = @varLogMsg    + ' - ' + cast (@@RowCount As VarChar)
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg   
 
DROP TABLE #ETS_EOIPRODUCTSTATUS
 
/*************************************************************************      
 Dynamic Mapping - DataIOGeneric   
*************************************************************************/      
SET @varLogMsg = 'Dynamic Mapping for DataIOGenericiMax Table Population'      
      
EXEC sp_br_DataIO_DynamicMapping @intClientID,      
         @intJobID,      
         @intSystemID,      
         @intJobRunLogID,      
         2      
      
IF @@ERROR != 0       
 BEGIN      
  SET  @intError = 1      
  GOTO  ERRORHANDLER      
 END      
      
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg     
  
 
/*************************************************************************      
 Update the Product codes for Stanton Optical
*************************************************************************/      
SET @varLogMsg = 'Update the Product codes for Stanton Optical'
      
Update Benefit
	Set Benefit.Field7 =	Case Benefit.Field7
								When '28-062' Then '28-061'
								When '28-067' Then '28-066'
								Else Benefit.Field7
							End
From DataIOGenericiMax Sponsor
Inner Join DataIOGenericiMax Cont
	On Cont.mapJobID = @intJobID
	And Cont.KeyField1 = Sponsor.KeyField1
	And Cont.mapRecordType = 'Con'
Inner Join DataIOGenericiMax Member
	On Member.mapJobID = @intJobID
	And Member.KeyField2 = Cont.KeyField3
	And Member.mapRecordType = 'Mem'
Inner Join DataIOGenericiMax Benefit
	On Benefit.mapJobID = @intJobID
	And Benefit.KeyField1 = Member.KeyField1
	And Benefit.mapRecordType = 'Ben'
Where Sponsor.mapJobID = @intJobID
And Sponsor.mapRecordType = 'Spon'
And Sponsor.KeyField1 = 'STA508'
And Benefit.Field7 In ('28-062','28-067')
  
  
Set @varLogMsg = @varLogMsg + ' - ' + cast (@@RowCount As varchar)
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg     
  
  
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
