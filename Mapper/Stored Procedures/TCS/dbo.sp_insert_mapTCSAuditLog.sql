      
  --  exec dba.StageToDbo  
      
CREATE procedure [STAGE].[sp_insert_mapTCSAuditLog]      
 (       
  @intmapJobID  int,      
  @strFileName  varchar(100),      
  @strTCSCustomerNumber [varchar](50) ,      
  @strExtractDate [varchar](50) ,      
  @intNewAuditLogID bigint = Null output      
 )      
      
AS      
      
BEGIN      
      
      
/******************************************************************        
Purpose :  This Proc insert a row to the mapTCSAuditLog table        
        
          
Returns : New Unique ID      
        
Authors : G Finn  06/08/2012        
        
History :       
      
Notes:        
*/      
      
      
 INSERT INTO mapTCSAuditLog      
 (      
  [mapJobID],       
  [OriginalFileName],       
  [TCSCustomerNumber],       
  [ExtractDate]      
 )      
 VALUES       
 (      
  @intmapJobID,       
  @strFileName,       
  @strTCSCustomerNumber,       
  @strExtractDate      
         
 )      
      
      
SET @intNewAuditLogID = @@Identity      
      
END      
      
      
      