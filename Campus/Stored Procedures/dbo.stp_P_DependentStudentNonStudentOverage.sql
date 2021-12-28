if exists (select * from sysobjects WHERE id = object_id(N'[dbo].[stp_P_DependentStudentNonStudentOverage]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_P_DependentStudentNonStudentOverage]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

CREATE Procedure dbo.stp_P_DependentStudentNonStudentOverage
	@intDependentCoveragesID int, 
	@SetFlagValue tinyint,
	@EmailFlag int = 0,
	@intPersonsID int,
	@intPersonsCoverageID int,
	@intDependentsID int

AS

/********************************************************************************
FOR:		stp_P_DependentStudentNonStudentOverage
CAMPUS VERSION: 6.6
DATE CREATED:	05/16/2005
AUTHOR: 	Carlis Knight

MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
5/23/2005	yogesh			changed this stored procedure to accept new parameters and 
							update the dependent coverage
________________________________________________________________________________
********************************************************************************/

SET NOCOUNT ON

Declare @intEmailRequestID int

BEGIN
	Update DependentCoverage
		Set	OverageCoverageFlag = @SetFlagValue,
			eeElectionTypeID = 3,
			ReasonID = 0, 
			ReasonText = null, 
			AuditLogonID = -5  
	where DependentCoveragesID = @intDependentCoveragesID			
	
	
	If @EmailFlag > 0
		exec stp_email_insert_request  	@EmailFlag,
						@intPersonsID,
						@intPersonsCoverageID,
						Null,
						Null,
						Null,
						Null,
						-5,
						@intEmailRequestID Output,
						@intDependentsID
								
END
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
