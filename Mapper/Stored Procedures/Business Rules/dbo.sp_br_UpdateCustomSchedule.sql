create procedure stage.sp_br_UpdateCustomSchedule
								(
								@intTablesID int,
								@varDateList varchar(7000)
								)


AS


/******************************************************************
Purpose :	This Proc will load the mapJobsSendDates table with
			new rows for custom schedules per the date list passed into
			the procedure

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Eric Vaughn (Added by Richard W Collins)		11/01/2007
															TD #2613 (BAEDI) and ITG #65435	

History:	
			
Notes:		

Sample:


DECLARE @intTablesID		int
DECLARE @varDateList		varchar(7000)

SET 	@intTablesID 			= 159
SET		@varDateList		= '1/3/2008,1/10/2008'

EXEC sp_br_UpdateCustomSchedule @intTablesID,@varDateList
*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(255)


SET NOCOUNT ON


/*

	
DECLARE @intTablesID		int
DECLARE @varDateList		varchar(7000)

SET 	@intTablesID 			= 159
SET		@varDateList		= '1/3/2008,1/10/2008'
	
	
*/


DECLARE @SendDate datetime, @Pos int
 
 SET @varDateList = LTRIM(RTRIM(@varDateList))+ ','
 SET @Pos = CHARINDEX(',', @varDateList, 1)
 
IF REPLACE(@varDateList, ',', '') <> ''
BEGIN
	WHILE @Pos > 0
	BEGIN
		SET @SendDate = LTRIM(RTRIM(LEFT(@varDateList, @Pos - 1)))
   		IF @SendDate <> ''
   		BEGIN
   			IF(ISDATE(@SendDate)=1)
   			BEGIN
    			INSERT INTO mapJobsSendDate (TablesID,SendDate,SendFlag) VALUES (@intTablesID,Convert(varchar,@SendDate,101),0)
    		END
   		END
   		SET @varDateList = RIGHT(@varDateList, LEN(@varDateList) - @Pos)
   		SET @Pos = CHARINDEX(',', @varDateList, 1)
 
  	END
END 




RETURN 


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem Executing ' + @varSPName
			WHEN 2 THEN 'Error There was a problem at the conclusion of this stored procedure'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
