SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_br_emploc    Script Date: 4/5/2002 10:25:30 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_br_emploc]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_br_emploc]
GO



CREATE procedure [dbo].[sp_br_emploc](	@intEmployersId int, 
				@intJobId int,
				@varTableName varchar(30))
				
/******************************************************************
Purpose :   	This will Update the table passed in, and the Field: EmployersLocationID
		with what is in 'camEmployersLocation'
		This table should be updated before this proc is run to 
			make sure that it holds the latest data.
			Otherwise we could get to it with a linked server
		
Inputs  :   	EmployersID
		JobID
		The table to execute the changes on
		
Returns :   	None
*******************************************************************/
			
AS

DECLARE @varSQL 	varchar(1000)
DECLARE @varErrorWhere  varchar(1600)
SET NOCOUNT ON

SET @varSQL = 'UPDATE INPT
	       SET INPT.EmployersLocationID = CEL.EmployersLocationID 
	       FROM ' + @varTableName + ' INPT inner join camEmployersLocation CEL ON INPT.mapEmployersID = CEL.EmployersID
	       WHERE INPT.mapEmployersID = ' + CONVERT(VARCHAR(20),@intEmployersId) +
	      ' AND INPT.mapJobsID = ' + CONVERT(VARCHAR(20),@intJobId ) +
	      ' AND LTRIM(RTRIM(ISNULL(INPT.emp_fac,'''')))  + LTRIM(RTRIM(ISNULL(INPT.emp_loc,'''')))  = LTRIM(RTRIM(CEL.EmployerKey))
	      				  		
	        AND  ISNULL(INPT.ERRORFLAG,0) = 0'

--Print @varSQL
exec (@varSQL)

--Error Logging 


SET @varSQL = 	'UPDATE ' + @varTableName +
		' SET ERRORFLAG = 1 
		 WHERE EmployersLocationID IS NULL OR LTRIM(EmployersLocationID) = '''''
exec(@varSQL)
SET @varErrorWhere = 'FROM ' + @varTableName + ' P WHERE EmployersLocationID IS NULL OR LTRIM(EmployersLocationID) = '''''

exec sp_ec_genErr	@intJobId ,
			'EmployersLocationID',
                        'mandatory_value',
                        @varErrorWhere

GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

