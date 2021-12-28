CREATE PROCEDURE stage.sp_834_DataIO_ChangeIncludeInFileFlag  
        (  
        @intClientID     int,   
        @intJobID      int,  
        @varSourceTableName   varchar(255),  
        @tinySourceIncludeInFile tinyint,  
        @intJoinOnAdditionalInfo int = 0,  
        @intPrintSQLOnly   int = 0  
        )  
  
  
AS  
  
  
/******************************************************************  
Purpose : This procedure will perform track changes for Loop 2200 from current data & archived data  
  
Inputs  :   ClientID  
   JobID  
   JobRunLogID  
   TestMode  
    
Returns :   None  
  
Authors : Bobby Viall   10/13/2010  
  
History : Bobby Viall   10/07/2011  
     Tightened joins by adding OptionBAFFCode  
  
Notes :  
  
*******************************************************************/  
  
DECLARE @intError   int  
DECLARE @varMessage   varchar(255)  
DECLARE @varSPName   varchar(50)  
  
DECLARE @varStoredProc varchar(200)  
DECLARE @varLogMsg  varchar(500)  
  
DECLARE @varTargetTableName varchar(255)  
DECLARE @varSQL    varchar(1000)  
  
  
/**********************************************  
 Create a cursor and get the tablenames  
**********************************************/  
SET @varLogMsg = 'Cursor: List of table names'  
  
DECLARE Csr CURSOR FAST_FORWARD FOR  
 SELECT TableName  
 FROM mapTables  
 WHERE  mapTableTypeID = 12  
  AND TableName  != @varSourceTableName  
  
IF @@ERROR != 0   
 BEGIN  
  SET @intError = 1  
  GOTO ERRORHANDLER  
 END  
   
   
SET @varLogMsg = 'Cursor: Update IncludeInFile flag'  
  
SET NOCOUNT ON  
OPEN Csr  
FETCH NEXT FROM Csr INTO @varTargetTableName  
WHILE (@@fetch_status <> -1)  
 BEGIN  
  IF (@@FETCH_STATUS <> -2)  
   BEGIN  
    IF(@intJoinOnAdditionalInfo = 1)  
     BEGIN  
      SET @varLogMsg = 'Update: IncludeInFile flag using AdditionalInfo'  
  
      SET @varSQL = ' UPDATE DOT  
          SET  IncludeInFile    = ' + CAST(@tinySourceIncludeInFile as varchar) + '  
          FROM ' + @varTargetTableName + ' DOT  
          INNER JOIN ' + @varSourceTableName + ' DOS  
           ON DOT.mapJobID    = DOS.mapJobID  
           AND DOT.MemberID    = DOS.MemberID  
           AND IsNULL(DOT.OptionBAFFCode,'''') = IsNULL(DOS.OptionBAFFCode,'''')  
           AND DOT.AdditionalInformation = DOS.AdditionalInformation  
          WHERE DOT.mapJobID    = ' + CAST(@intJobID as varchar) + '  
           AND DOS.IncludeInFile   = ' + CAST(@tinySourceIncludeInFile as varchar)  
     END  
    ELSE  
     BEGIN  
      SET @varLogMsg = 'Update: IncludeInFile flag not using AdditionalInfo'  
        
      SET @varSQL = ' UPDATE DOT  
          SET  IncludeInFile  = ' + CAST(@tinySourceIncludeInFile as varchar) + '  
          FROM ' + @varTargetTableName + ' DOT  
          INNER JOIN ' + @varSourceTableName + ' DOS  
           ON DOT.mapJobID  = DOS.mapJobID  
           AND DOT.MemberID  = DOS.MemberID  
           AND IsNULL(DOT.OptionBAFFCode,'''') = IsNULL(DOS.OptionBAFFCode,'''')  
          WHERE DOT.mapJobID  = ' + CAST(@intJobID as varchar) + '  
           AND DOS.IncludeInFile = ' + CAST(@tinySourceIncludeInFile as varchar)  
     END  
      
    IF (@intPrintSQLOnly = 1)  
     PRINT (@varSQL)  
    ELSE  
     EXEC (@varSQL)  
  
    IF @@ERROR != 0   
     BEGIN  
      SET @intError = 1  
      GOTO ERRORHANDLER  
     END  
      
   END  
  FETCH NEXT FROM Csr INTO @varTargetTableName  
       
 END  
CLOSE Csr  
DEALLOCATE Csr  
  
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