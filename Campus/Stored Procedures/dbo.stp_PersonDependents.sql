SET QUOTED_IDENTIFIER OFF SET ANSI_NULLS  ON 
GO
IF EXISTS (SELECT  * FROM sysobjects 
		WHERE ID = object_id(N'[dbo].[stp_PersonDependents]') 
			AND OBJECTPROPERTY(id, N'IsProcedure') = 1)
	DROP PROCEDURE [dbo].[stp_PersonDependents]
GO
/******************************************************************************************
PROCEDURE NAME:	stp_PersonDependents
AUTHOR:		Srikanth Mannam
DATE CREATED:	06/12/2002
DESCRIPTION:	
MODIFICATION HISTORY:
DATE		MODIFIED BY	MODIFICATION
----------  	-----------   	------------------------------------------------------------

********************************************************************************************/
CREATE PROCEDURE [dbo].[stp_PersonDependents]
(
	@intPersonsID	INT
)
WITH ENCRYPTION
AS
SELECT 	Distinct D.*, DR.RelationType, R.RelationShipName 
FROM 	Dependents D, 
	EmployerDependentRelation R , eeDependentRelation DR, Persons P
WHERE d.eeDependentRelationID =  R.eeDependentRelationID and 
	DR.eeDependentRelationID =  R.eeDependentRelationID and
	D.PersonsID = p.PersonsID and r.EmployersID = p.EmployersID
	AND D.PersonsID = @intPersonsID
	AND isBeneficiary & 0x02 = 0x02 

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
GRANT  EXECUTE  ON [dbo].[stp_PersonDependents]  TO [eeCampus]
GO