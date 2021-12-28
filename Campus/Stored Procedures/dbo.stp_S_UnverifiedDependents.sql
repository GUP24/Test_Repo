IF EXISTS (SELECT * FROM SYSOBJECTS 	WHERE ID = OBJECT_ID(N'[dbo].[stp_S_UnverifiedDependents]')  AND OBJECTPROPERTY(ID, N'IsProcedure') = 1)
	DROP PROCEDURE [dbo].[stp_S_UnverifiedDependents]
GO

SET QUOTED_IDENTIFIER  ON    SET ANSI_NULLS  ON 
GO

CREATE PROCEDURE dbo.stp_S_UnverifiedDependents
	@PersonsID int

AS

/**********************************************************************************************************************************************
--ProcedureName	: stp_S_UnverifiedDependents
	-- Purpose	: Returns the list dependents for a person that are in the unverified status
	-- Created By	: Carlis Knight
	-- Created On	: 1/25/2008

-- Modifications	:
Date			Name			Description

**********************************************************************************************************************************************/

SELECT	d.*,edr.RelationShipName
FROM	Dependents d
		INNER JOIN EmployerDependentRelation edr ON d.EmployersID = edr.EmployersID AND d.eeDependentRelationID = edr.eeDependentRelationID
WHERE	PersonsID = @PersonsID
		AND VerificationFlag = 0
		AND IsBeneficiary IN (2,3)

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO