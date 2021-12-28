SET QUOTED_IDENTIFIER OFF SET ANSI_NULLS  ON 
GO
IF EXISTS (SELECT  * FROM sysobjects 
		WHERE ID = object_id(N'[dbo].[stp_PersonBySSN]') 
			AND OBJECTPROPERTY(id, N'IsProcedure') = 1)
	DROP PROCEDURE [dbo].[stp_PersonBySSN]
GO
/******************************************************************************************
PROCEDURE NAME:	stp_PersonBySSN
AUTHOR:		Srikanth Mannam
DATE CREATED:	06/12/2002
DESCRIPTION:	
MODIFICATION HISTORY:
DATE		MODIFIED BY	MODIFICATION
----------  	-----------   	------------------------------------------------------------
********************************************************************************************/
CREATE PROCEDURE [dbo].[stp_PersonBySSN]
(
	@intAdministrationID	INT,
	@intEmployersID INT,
	@strSSN		VARCHAR(11)
)
WITH ENCRYPTION
AS
SELECT 	P.*
FROM 	Persons P, EmpLocationAdmin ELA
WHERE 	P.EmployersLocationID =ELA.EmployersLocationID
	and P.EmployersID = @intEmployersID 
	AND ssn = @strSSN 
	AND AdministrationID = @intAdministrationID 
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
GRANT  EXECUTE  ON [dbo].[stp_PersonBySSN]  TO [eeCampus]
GO