CREATE PROCEDURE stage.sp_Sync_InsertUpdate_mapFileSorter          
 (            
   @ID INT      
     ,@mapJobID  INT          
      ,@mapFileCreatorID INT          
      ,@ProcessOrder INT          
      ,@ColumnStartPosition INT          
      ,@ColumnLength INT          
      ,@ColumnName VARCHAR(50)          
      ,@SortOrder CHAR(4)          
      ,@Active BIT          
            
 )          
          
          
AS          
          
          
/******************************************************************          
Purpose : This Proc will           
          
            
Returns :   None          
          
Authors : Gaye Finn  05/05/2011          
          
History:           
          
Notes:            
          
          
*******************************************************************/          
          
          
DECLARE @varMessage  varchar(255)          
DECLARE @varSPName  varchar(50)          
          
BEGIN TRY          
          
INSERT INTO [mapFileSorter]          
    (      
   [ID]        
  ,[mapJobID]          
  ,[mapFileCreatorID]          
  ,[ProcessOrder]          
  ,[ColumnStartPosition]          
  ,[ColumnLength]          
  ,[ColumnName]          
  ,[SortOrder]          
  ,[Active]          
        
  )          
          
VALUES          
 (   
    @ID         
      ,@mapJobID            
      ,@mapFileCreatorID           
      ,@ProcessOrder           
      ,@ColumnStartPosition           
      ,@ColumnLength           
      ,@ColumnName           
      ,@SortOrder           
      ,@Active           
             
 )          
          
END TRY          
          
BEGIN CATCH          
          
 --Get the SP Name          
 SELECT @varSPName = OBJECT_NAME(@@PROCID)          
          
 -- Store the Error Message in the var          
 SELECT @varMessage = @varSPName + ':' + ERROR_MESSAGE()          
           
 RAISERROR(@varMessage, 16, 1)          
          
 END CATCH; 

go
dba.stagetodbo
go
