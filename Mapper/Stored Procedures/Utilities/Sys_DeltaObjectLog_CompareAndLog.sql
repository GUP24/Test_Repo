CREATE PROCEDURE stage.Sys_DeltaObjectLog_CompareAndLog 
@DbServer VARCHAR(50)
	,@DbName VARCHAR(50)
	,@ObjectType VARCHAR(50)
	,@ObjectOwner VARCHAR(100)
	,@ObjectName VARCHAR(255)
	,@Script VarChar(MAX)
AS
BEGIN
set nocount on



/********************************************************************************************************************
Date		:	12/8/15
Author		:	Huse
Description	:	Used by SQL Delta Logger

MODIFICATION – HISTORY
Date		Change Request	Developer		Description
								
*********************************************************************************************************************/
--------------------------------------------------------------
DECLARE @OrigScript VarChar(Max)
DECLARE @Status INT
	SET @Status = 1 -- 0=MATCH 1=INSERT 2=CHANGE

	--Get current timestamp
	DECLARE @CurrentTime DATETIME
	SET @CurrentTime = GETDATE()	

	--Try to find an existing version of this object
	DECLARE @ObjectId INT

	select top 1 @ObjectId = ObjectId 
	FROM Sys_ObjectLog 
	WHERE 
		DbServer = @DbServer
		AND DbName = @DbName
		AND ObjectType = @ObjectType
		AND ObjectOwner = @ObjectOwner
		AND ObjectName = @ObjectName
		AND EndTimestamp IS NULL


  --If an existing entry was found, then compare
	IF @ObjectId IS NOT NULL BEGIN
	
		SELECT @OrigScript=Script 
		FROM Sys_ObjectLog 
		WHERE ObjectId = @ObjectId
     
		if LEN(@OrigScript) = LEN(@Script) and @OrigScript = @Script
		begin
			return 0 -- match
		end

		UPDATE dbo.Sys_ObjectLog
		SET EndTimestamp = @CurrentTime
		WHERE ObjectId = @ObjectId

		SET @Status = 2 -- CHANGE


  --   --If the new script is different, then close the existing entry
  --     IF ((LEN(@OrigScript) <> LEN(@Script)) OR (@OrigScript<>@Script))
  --      BEGIN
		--	UPDATE dbo.Sys_ObjectLog
		--		SET EndTimestamp = @CurrentTime
		--		WHERE ObjectId = @ObjectId
		--	SET @Status = 2 -- CHANGE
		----Else, if there are no changes, then just return now
		--END 
		--ELSE BEGIN
		--	RETURN 0 -- MATCH
		--END
	END
	
	DECLARE @ChangeType VARCHAR(15)
	
	IF @STATUS = 2 SET @ChangeType = 'CHANGED'	
	IF @STATUS = 1 SET @ChangeType = 'INSERTED'	

	--Insert new object
		INSERT dbo.Sys_ObjectLog (DbServer, DbName, ObjectType, ObjectOwner, ObjectName, Script, StartTimestamp, EndTimestamp, ChangeType)
		VALUES (@DbServer, @DbName, @ObjectType, @ObjectOwner, @ObjectName, @Script, @CurrentTime, NULL, @ChangeType)

	RETURN @STATUS
END

go
dba.stagetodbo
go
