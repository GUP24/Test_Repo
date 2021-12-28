CREATE PROCEDURE stage.sp_JobLogic_Farmington_VBBilling        
(          
 @intClientID  as int,           
 @intJobID   as int,        
 @intSystemID  as int,        
 @intJobRunLogID  as int,        
 @intTestMode  as int,        
 @intAuditMode  as int,        
 @intTrackChanges as int        
)          
AS Begin         
/******************************************************************          
Purpose : This Proc will add header records to DataIOGenericVBBilling for Farmington VBBilling (JobID: 4739)          
             
Inputs : mapClientID        
   mapJobID        
   mapSystemID        
   mapJobRunLogID        
   mapDirectionFlag        
       
Returns : None        
Authors : Seamus Cunningham 12-October-2016        
History:          
Notes :        
        
DECLARE @intClientID    int           
DECLARE @intJobID      int        
DECLARE @intSystemID  int        
DECLARE @intJobRunLogID  int        
DECLARE @intTestMode    int        
DECLARE @intAuditMode    int        
DECLARE @intTrackChanges int        
        
SET @intClientID = 50025        
SET @intJobID     = 4739        
SET @intSystemID = 3        
SET @intJobRunLogID = -1        
SET @intTestMode   = 1        
SET @intAuditMode   = 0        
SET @intTrackChanges= 0        
        
EXEC sp_JobLogic_Farmington_VBBilling @intClientID, @intJobID, @intSystemID, @intJobRunLogID, @intTestMode, @intAuditMode, @intTrackChanges        
*******************************************************************/          
          
Declare @intError   int        
Declare @varMessage   varchar(2000)        
Declare @varSPName   varchar(100)        
Declare @varLogMsg   varchar(255)        
Declare @vcRegValue   varchar(255)        
Declare @VBUseChangeView int        
        
SET @varSPName = 'sp_JobLogic_Farmington_VBBilling'        
        
 Begin Try        
        
  /*************************************************************************        
  Create Header Records in DataIOGenericVBBilling        
  *************************************************************************/        
  SET @varLogMsg = 'Get Use Change View Flag'        
        
  INSERT INTO DataIOGenericVBBilling (       
  mapJobID,    
  mapJobRunLogID,    
  mapDirectionFlag,    
  mapSystemID,    
  mapClientID,    
  mapRecordType,    
  KeyField1,    
  KeyField2,    
  KeyField3,    
  Field1,    
  Field2,    
  Field3,    
  Field4,    
  Field5,    
  Field15,    
  Field22 -- Used for sorting     
)      
      
Select       
 @intJobID,      
 @intJobRunLogID,      
 0,      
 @intSystemID,      
 @intClientID,      
 'H',      
 D.Field1,      
 D.Field1,      
 'H',      
 D.Field1,       
 '000',       
 '0000000000FARMI',      
      
 'NGTON' +      
 Case WHEN D.Field22 = 'CLONE'   Then replace(Convert (Varchar, (DATEADD(mm, DATEDIFF(mm, 0, GETDATE()), 0)),101 ),'/','')  Else replace(Convert (Varchar, (DATEADD(mm, DATEDIFF(mm, 0, GETDATE()) + 1, 0)),101 ),'/','') END +      
 replace(Convert (Varchar, GETDATE(),101 ),'/','') +       
 RIGHT('000000000' + REPLACE(CAST(sum( convert( decimal(10,2), D.Field21)) as varchar), '.', ''), 9),      
      
 '000000000           ',      
 '2' ,    
     
 Case WHEN D.Field22 = 'CLONE' Then D.Field22    
 Else null End     
      
From DataIOGenericVBBilling D      
WHERE D.mapJobID = @intJobID      
and mapJobRunLogID = @intJobRunLogID    
and mapRecordType = 'D'    
Group by D.Field1, D.Field22      
        
        
  Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar,@@RowCount)        
  Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg        
        
 End Try        
        
 Begin Catch        
         
 --Get the SP Name          
SELECT @varSPName = OBJECT_NAME(@@PROCID)


          
 -- Store the Error Message in the var          
 SELECT @varMessage =           
  CASE @intError          
   WHEN 1 THEN 'Error - There was a problem inserting Header Records in DataIOGenericVBBilling.'        
  END          
          
 --This will Raise the Error with the SP Name :: Error Message Set Above          
 SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')          
 RAISERROR(@varMessage, 16, 1)          
          
 End Catch        
End 

