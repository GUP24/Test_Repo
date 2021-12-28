CREATE PROCEDURE stage.Sys_DeltaObjectLog_CloseDeletedEntries @DbServer VARCHAR(50)
																	,@DbName VARCHAR(50)
																	,@ObjectTypes VARCHAR(10)
																	,@ActiveObjs Nvarchar(MAX)

AS

--Declare deleted object counter
DECLARE @DeletedCount INT
SET @DeletedCount = 0

--Get current timestamp
DECLARE @CurrentTime DATETIME
SET @CurrentTime = GETDATE()	

DECLARE @Doc INT


/********************************************************************************************************************
Date		:	12/8/15
Author		:	Huse
Description	:	Used by SQLDelta

MODIFICATION – HISTORY
Date		Change Request	Developer		Description
								
*********************************************************************************************************************/


--Get the Report Parms based on the instance id passed in...
DECLARE @tblActiveObjs TABLE 
(
DbServer VARCHAR(50), 
DbName VARCHAR(50),
ObjectType VARCHAR(50),
ObjectOwner VARCHAR(100),
ObjectName VARCHAR(255)
)

EXEC sp_xml_preparedocument @Doc OUTPUT, @ActiveObjs
 
INSERT INTO @tblActiveObjs (DbServer,DbName,ObjectType,ObjectOwner,ObjectName)
SELECT DbServer, DbName, ObjectType, ObjectOwner, ObjectName
FROM OPENXML (@doc, '/ArrayOfObjectLog/ObjectLog',2)
			WITH (DbServer VARCHAR(50),
							DbName VARCHAR(50),
							ObjectType VARCHAR(50),
							ObjectOwner VARCHAR(100),
					ObjectName VARCHAR(255))


---------------------------------------------------
-- Insert statements for procedure here
DECLARE @ObjectId INT, 
	@ObjectType VARCHAR(50), 
	@ObjectOwner VARCHAR(100), 
	@ObjectName VARCHAR(255)
	
DECLARE DeletedObjectsCursor CURSOR FOR 
SELECT ObjectId, ObjectType, ObjectOwner, ObjectName 
FROM Sys_ObjectLog 
WHERE NOT EXISTS (SELECT * 
					FROM @tblActiveObjs t 
					WHERE t.DbServer = Sys_ObjectLog.DbServer
						AND t.DbName = Sys_ObjectLog.DbName
						AND t.ObjectType = Sys_ObjectLog.ObjectType
						AND t.ObjectOwner = Sys_ObjectLog.ObjectOwner
						AND t.ObjectName = Sys_ObjectLog.ObjectName
					) 
			AND Sys_ObjectLog.EndTimestamp IS NULL
			AND Sys_ObjectLog.DbServer = @DbServer
			AND Sys_ObjectLog.DbName = @DbName
			AND CHARINDEX(LEFT(Sys_ObjectLog.ObjectType,1),@ObjectTypes)>0
	
OPEN DeletedObjectsCursor
FETCH NEXT FROM DeletedObjectsCursor INTO @ObjectId, @ObjectType, @ObjectOwner, @ObjectName
WHILE @@FETCH_STATUS = 0
BEGIN
	--Close object that was deleted
		UPDATE Sys_ObjectLog
		SET EndTimestamp = @CurrentTime WHERE ObjectId = @ObjectId

	--Insert log entry for deletion
		INSERT dbo.Sys_ObjectLog (DbServer, DbName, ObjectType, ObjectOwner, ObjectName, Script, StartTimestamp, EndTimestamp, ChangeType)
		VALUES (@DbServer, @DbName, @ObjectType, @ObjectOwner, @ObjectName, '', @CurrentTime, @CurrentTime, 'DELETED')

		--Increment deleted object counter
		SET @DeletedCount = @DeletedCount + 1

	-- Get the next author
	FETCH NEXT FROM DeletedObjectsCursor INTO @ObjectId, @ObjectType, @ObjectOwner, @ObjectName
END
	
CLOSE DeletedObjectsCursor
DEALLOCATE DeletedObjectsCursor
EXEC sp_xml_removedocument @Doc

RETURN @DeletedCount


go
dba.stagetodbo
go
