SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_Util_UpdateOrgFields    Script Date: 4/5/2002 10:25:45 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_Util_UpdateOrgFields]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_Util_UpdateOrgFields]
GO



CREATE procedure [dbo].[sp_Util_UpdateOrgFields](@intEmployersId int, 
				      	@intJobId int,
				  	@varBAFFOrgTableName varchar(30))
				  	
/******************************************************************
Purpose :   	This will update the campusOrgFieldValues Table
		with what is in 'camOrgFieldsValues'
		This table should be updated before this proc is run to 
			make sure that it holds the latest data.
			Otherwise we could get to it with a linked server
			
		ex.
			OrgField1 Contains Department info.  in the Campus table we need to 
			have the ID it relates to.  This proc will get the value that should 
			be associated with it using the Label that we pass in to Get (Like Department)
		
Inputs  :   	EmployersID
		JobID
		The table to execute the changes on
		Column that should be updated
		Field Label that will be used to filter the camOrgFieldsValues
		
Returns :   	None
*******************************************************************/

AS

DECLARE @varSQL 	varchar(1000)
DECLARE @varErrorWhere  varchar(1600)
DECLARE @varColumnName 	varchar(255)
DECLARE @varTableName	varchar(255)
DECLARE @varFieldLabel	varchar(500)

SET NOCOUNT ON

SET @varSQL = 'UPDATE INPT
	       SET INPT.' + @varColumnName + ' = COFV.OrgFieldID 
	        FROM ' + @varTableName + ' INPT INNER JOIN  camOrgFieldsValues COFV ON INPT.mapEmployersID = COFV.EmployersID
	        WHERE INPT.mapEmployersID = ' + CONVERT(VARCHAR(20),@intEmployersId) +
	      ' AND INPT.mapJobsID = ' + CONVERT(VARCHAR(20),@intJobId ) +
	      ' AND ISNULL(INPT.ERRORFLAG,0) = 0 
	        AND UPPER(LTRIM(RTRIM(COFV.OrgFieldLabel))) = UPPER(''' +  @varFieldLabel + ''')
		AND UPPER(LTRIM(RTRIM(COFV.OrgFieldValue))) = UPPER(LTRIM(RTRIM(INPT.' +  @varColumnName + ')))'

--Print @varSQL
exec (@varSQL)
SET @varErrorWhere = 'FROM ' + @varTableName + ' P WHERE P.' + @varColumnName + ' IS NULL OR LTRIM(P.' + @varColumnName + ') = '''''
--Error Logging 


SET @varSQL = 	'UPDATE ' + @varTableName +
		' SET ERRORFLAG = 1 
		 WHERE ' + @varColumnName + ' IS NULL OR ltrim(' + @varColumnName + ') = '''''
exec(@varSQL)

exec sp_ec_genErr	@intJobId ,
			@varColumnName,
                        'mandatory_value',
			@varErrorWhere
                       

GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

