SET QUOTED_IDENTIFIER OFF SET ANSI_NULLS  ON 
GO
IF EXISTS (SELECT  * FROM sysobjects 
		WHERE ID = object_id(N'[dbo].[stp_PersonPerEmployer]') 
			AND OBJECTPROPERTY(id, N'IsProcedure') = 1)
	DROP PROCEDURE [dbo].[stp_PersonPerEmployer]
GO
/******************************************************************************************
PROCEDURE NAME:	stp_PersonPerEmployer
AUTHOR:		Srikanth Mannam
DATE CREATED:	06/12/2002
DESCRIPTION:	
MODIFICATION HISTORY:
DATE		MODIFIED BY	MODIFICATION
----------  	-----------   	------------------------------------------------------------

********************************************************************************************/
CREATE PROCEDURE [dbo].[stp_PersonPerEmployer]
(
	@intEmployersID	INT
)
WITH ENCRYPTION
AS

SELECT * 
FROM 	persons P, 
	Classes C, 
	EmployersLocation L 
WHERE P.eeClassID = C.eeClassID 
AND L.EmployersLocationID = P.EmployersLocationID 
AND C.EmployersID = L.EmployersID 
AND L.EmployersID = @intEmployersID
AND P.TerminationDate is null 
ORDER BY 	LastName, 
		FirstName

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
GRANT  EXECUTE  ON [dbo].[stp_PersonPerEmployer]  TO [eeCampus]
GO