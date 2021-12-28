/****** Object:  Trigger [dbo].[Trg_PersonsQuestionResponse_History]    Script Date: 03/11/2009 15:47:52 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE Trigger [dbo].[Trg_PersonsQuestionResponse_History] on [dbo].[PersonsQuestionResponse] for Insert,Update 

as 

IF NOT EXISTS (SELECT UserID FROM eeTriggerBypassUser WHERE UserID = system_user)
BEGIN

	declare @UpdateNumber money   

	select  @UpdateNumber  = max(dual) + 0.0001 from dual  

	insert into PersonsQuestionResponseHistory 
		select *,@UpdateNumber, GetDate() 
		from inserted 

	update dual set dual = @UpdateNumber   

	UPDATE	PersonsQuestionResponse 
	SET		DataChangeDate = getdate()  
	FROM	Inserted i
			INNER JOIN PersonsQuestionResponse pqr
				ON i.PersonsID = pqr.PersonsID AND i.ProductsID = pqr.ProductsID AND i.eeQuestionID = pqr.eeQuestionID

END
