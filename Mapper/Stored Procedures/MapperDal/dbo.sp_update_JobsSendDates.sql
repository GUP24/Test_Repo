CREATE procedure [STAGE].[sp_update_JobsSendDates]     
(
	@mapJobsSendDateID int,
	@TablesID int,
	@SendDate char(10),
	@SendFlag bit,
	@intModifyCode int
)
AS      
      
/******************************************************************      
Purpose :	This Proc will modify the mapJobsSendDate table based on
			the parameters passed in

Inputs	:	mapJobsQueue column values
			@intModifyCode - 1 = Add, 2 = Update, 3 = Delete							
			
Authors :	Jeremy Gannaway		12/15/2012

History	:       

*******************************************************************/      

IF (@intModifyCode = 1) --Insert
BEGIN
	INSERT INTO mapJobsSendDate 
	(
		 [TablesID]
		,[SendDate]
		,[SendFlag]
	) 
	VALUES
	(
		 @TablesID
		,@SendDate
		,@SendFlag		
	)
END
ELSE IF (@intModifyCode = 2) --Update
BEGIN
	UPDATE mapJobsSendDate
	SET  [TablesID] = @TablesID
		,[SendDate] = @SendDate
		,[SendFlag] = @SendFlag		
	WHERE [mapJobsSendDateID] = @mapJobsSendDateID
END
ELSE IF (@intModifyCode = 3) --Delete
BEGIN
	DELETE FROM mapJobsSendDate
	WHERE [mapJobsSendDateID] = @mapJobsSendDateID
END

RETURN  
  
GO

EXEC DBA.StageToDBO

GO 
