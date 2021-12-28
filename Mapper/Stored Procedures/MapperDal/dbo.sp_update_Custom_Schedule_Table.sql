CREATE PROCEDURE stage.sp_update_Custom_Schedule_Table
(
	@intTablesID int,
	@varDescription varchar(50),
	@intModifyCode int
)

AS  
  
/******************************************************************  
Purpose	:	This Proc will modify the mapJobsQueue table based on
			the parameters passed in

Inputs	:	mapJobsQueue column values
			@intModifyCode - 1 = Add, 2 = Update, 3 = Delete	

Returns :	
  
Authors :	Jeremy Gannaway		12/12/2012
  
History	:    
 
Notes	:  

*******************************************************************/  

IF (@intModifyCode = 1) --Insert
BEGIN
	INSERT INTO mapScheduleTables 
	(
		 TablesID
		,Description
	) 
	VALUES
	(
		(SELECT MAX(TablesID) FROM mapScheduleTables) + 1,
		 @varDescription
	)
END
ELSE IF (@intModifyCode = 2) --Update
BEGIN
	UPDATE mapScheduleTables
	SET Description = @varDescription
	WHERE TablesID = @intTablesID
END
ELSE IF (@intModifyCode = 3) --Delete
BEGIN
	DELETE FROM mapScheduleTables
	WHERE TablesID = @intTablesID
END

RETURN  

GO

EXEC	dba.StageToDBO

GO